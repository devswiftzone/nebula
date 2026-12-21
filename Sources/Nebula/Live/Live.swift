// Live updates: parts of a page that change on every connected client when the
// server sends new HTML. They use server-sent events and htmx's SSE extension,
// which `NebulaScripts` loads.

/// The name of a stream of live updates, shared by the page and the server.
///
/// Declare your channels once, so the compiler checks every use:
///
/// ```swift
/// extension LiveChannel {
///     static let counter: LiveChannel = "counter"
/// }
/// ```
public struct LiveChannel: Hashable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    /// The event name sent on the wire. Line breaks are removed.
    public let name: String

    /// Creates a channel named `name`.
    public init(_ name: String) {
        self.name = String(name.unicodeScalars.filter { $0 != "\n" && $0 != "\r" })
    }

    /// Creates a channel from a string literal.
    public init(stringLiteral value: String) {
        self.init(value)
    }

    public var description: String { name }
}

/// Part of a page that every connected client sees change when the server sends
/// HTML on `channel`.
///
/// ```swift
/// Main {
///     Live(.counter) {
///         Counter(count: count)
///     }
/// }
/// .live()
/// ```
///
/// The page needs ``NebulaScripts`` (or ``HTMXScript`` and ``HTMXSSEScript``), and
/// one ancestor with ``AttributedHTML/live(at:)``. The content is replaced by what
/// the server sends with ``LiveHub/send(_:to:_:)``.
public struct Live<Content: HTML>: HTML {
    /// The channel whose updates replace the content.
    public var channel: LiveChannel
    /// The content shown until the first update.
    public var content: Content

    /// Creates a live region that shows `content` until `channel` sends new HTML.
    public init(_ channel: LiveChannel, @HTMLBuilder content: () -> Content) {
        self.channel = channel
        self.content = content()
    }

    public var body: some HTML {
        Div { content }.attribute("sse-swap", channel.name)
    }
}

extension AttributedHTML {
    /// Opens the page's live connection, which every ``Live`` region inside this
    /// element uses.
    ///
    /// Put it once on an element that holds all the live regions, such as `<main>`
    /// or `<body>`, so the page opens a single connection. `path` must match the
    /// server's `serveLive(at:)`.
    public func live(at path: String = LiveHub.defaultPath) -> Self {
        let extensions: String
        switch attributes["hx-ext"] {
        case let existing?? where !existing.isEmpty:
            let names = existing.split(separator: ",").map { $0.filter { $0 != " " } }
            extensions = names.contains("sse") ? existing : existing + ", sse"
        default:
            extensions = "sse"
        }
        return attribute("hx-ext", extensions).attribute("sse-connect", path)
    }
}

/// One server-sent event: HTML for a channel, ready to write to a connection.
public struct LiveEvent: Sendable {
    /// The event in the `text/event-stream` format, as UTF-8 bytes.
    public let bytes: [UInt8]

    /// Renders `content` as an event on `channel`.
    ///
    /// Every line of the HTML becomes its own `data:` line, so markup with line
    /// breaks arrives whole.
    public init(_ channel: LiveChannel, _ content: some HTML) {
        var html: [UInt8] = []
        content.render(into: &html)

        var bytes = Array("event: \(channel.name)\n".utf8)
        bytes.reserveCapacity(bytes.count + html.count + 16)
        bytes.append(contentsOf: "data: ".utf8)
        var index = html.startIndex
        while index < html.endIndex {
            let byte = html[index]
            if byte == UInt8(ascii: "\r") || byte == UInt8(ascii: "\n") {
                // \r\n, \r and \n all end a line in an event stream.
                let next = html.index(after: index)
                if byte == UInt8(ascii: "\r"), next < html.endIndex, html[next] == UInt8(ascii: "\n") {
                    index = next
                }
                bytes.append(contentsOf: "\ndata: ".utf8)
            } else {
                bytes.append(byte)
            }
            index = html.index(after: index)
        }
        bytes.append(contentsOf: "\n\n".utf8)
        self.bytes = bytes
    }

    /// Renders the HTML the builder gives as an event on `channel`.
    public init<Content: HTML>(_ channel: LiveChannel, @HTMLBuilder content: () -> Content) {
        self.init(channel, content())
    }

    private init(comment: String) {
        bytes = Array(": \(comment)\n\n".utf8)
    }

    /// An event already in the `text/event-stream` format.
    init(raw: String) {
        bytes = Array(raw.utf8)
    }

    /// A comment the browser ignores. It keeps idle connections open through proxies.
    public static let heartbeat = LiveEvent(comment: "heartbeat")

    /// The first bytes of every connection, so the response starts at once.
    static let connected = LiveEvent(comment: "connected")
}

/// The clients connected for live updates, and the way to send them HTML.
///
/// The server integrations connect clients to a hub: `app.serveLive()` with
/// NebulaVapor, `router.serveLive()` with NebulaHummingbird. Send updates from any
/// route:
///
/// ```swift
/// await LiveHub.shared.send(.counter) {
///     Counter(count: count)
/// }
/// ```
///
/// Use ``shared`` unless you need separate groups of clients, or a fresh hub in tests.
public actor LiveHub {
    /// The hub `serveLive()` uses when you pass none.
    public static let shared = LiveHub()

    /// The path the integrations serve live updates at, and ``AttributedHTML/live(at:)``
    /// connects to, by default.
    public static let defaultPath = "/_nebula/live"

    /// How often an idle connection gets a ``LiveEvent/heartbeat``, or `nil` for never.
    public nonisolated let heartbeat: Duration?

    /// One connected client: its scope, and where its updates are written.
    private struct Client {
        let scope: String?
        let continuation: AsyncStream<[UInt8]>.Continuation
    }

    private var clients: [Int: Client] = [:]
    /// The client IDs grouped by scope, so a send visits only its recipients
    /// instead of scanning every connection.
    ///
    /// Invariant: this index and `clients` move in lockstep — connect inserts into
    /// both, disconnect prunes both, finishAll clears both. `send` reads
    /// `clients[id]` for every indexed id and expects it never to be nil; a desync
    /// would silently drop scoped updates.
    private var idsByScope: [String?: Set<Int>] = [:]
    private var nextID = 0
    private var heartbeatTask: Task<Void, Never>?

    /// Creates a hub. A heartbeat every 25 seconds keeps connections open
    /// through proxies that close idle ones.
    public init(heartbeat: Duration? = .seconds(25)) {
        self.heartbeat = heartbeat
    }

    /// The number of connected clients.
    public var clientCount: Int { clients.count }

    /// Connects a client in `scope`. The server writes every element of the stream
    /// to the client's response; the client is removed when the stream ends.
    ///
    /// A scoped client receives only sends to its own scope; the default `nil`
    /// connects a public client, which receives only unscoped sends. Derive the
    /// scope from the signed-in user, so one user's updates never reach another.
    ///
    /// You only call it when you integrate a server that Nebula does not support.
    public func connect(scope: String? = nil) -> AsyncStream<[UInt8]> {
        connect(scope: scope, first: nil)
    }

    /// Connects a client whose first event, after the connected comment, is `first`.
    func connect(scope: String?, first: LiveEvent?) -> AsyncStream<[UInt8]> {
        // A client that cannot keep up loses its oldest updates, not the server's memory.
        let (stream, continuation) = AsyncStream.makeStream(
            of: [UInt8].self,
            bufferingPolicy: .bufferingNewest(64)
        )
        let id = nextID
        nextID += 1
        clients[id] = Client(scope: scope, continuation: continuation)
        idsByScope[scope, default: []].insert(id)
        continuation.onTermination = { [weak self] _ in
            Task { await self?.disconnect(id) }
        }
        continuation.yield(LiveEvent.connected.bytes)
        if let first {
            continuation.yield(first.bytes)
        }
        startHeartbeat()
        return stream
    }

    /// Sends `content` as an update on `channel`, to the clients in `scope`.
    ///
    /// The default `nil` sends only to public clients, never to scoped ones.
    public nonisolated func send(_ channel: LiveChannel, to scope: String? = nil, _ content: some HTML) async {
        await send(LiveEvent(channel, content), to: scope)
    }

    /// Sends the HTML the builder gives as an update on `channel`, to the clients
    /// in `scope`.
    ///
    /// The default `nil` sends only to public clients, never to scoped ones.
    public nonisolated func send<Content: HTML>(
        _ channel: LiveChannel,
        to scope: String? = nil,
        @HTMLBuilder content: () -> Content
    ) async {
        await send(LiveEvent(channel, content()), to: scope)
    }

    /// Sends an event to the clients whose scope equals `scope`.
    ///
    /// A scoped send reaches only connections of that scope; the default `nil`
    /// reaches only public (unscoped) connections, never scoped ones.
    public func send(_ event: LiveEvent, to scope: String? = nil) {
        for id in idsByScope[scope] ?? [] {
            clients[id]?.continuation.yield(event.bytes)
        }
    }

    /// Ends every connection, for example when the server shuts down. Clients that
    /// connect afterwards are served as usual.
    public func finishAll() {
        let finishing = clients.values
        clients.removeAll()
        idsByScope.removeAll()
        stopHeartbeat()
        for client in finishing {
            client.continuation.finish()
        }
    }

    private func disconnect(_ id: Int) {
        if let client = clients.removeValue(forKey: id) {
            // Scope keys are per-user host values: prune the bucket when its last client
            // leaves, or the index would keep an empty set for every scope that ever connected.
            if var ids = idsByScope[client.scope] {
                ids.remove(id)
                idsByScope[client.scope] = ids.isEmpty ? nil : ids
            }
        }
        if clients.isEmpty {
            stopHeartbeat()
        }
    }

    private func startHeartbeat() {
        guard let heartbeat, heartbeatTask == nil else { return }
        heartbeatTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: heartbeat)
                guard !Task.isCancelled, let self else { return }
                await self.sendHeartbeatToEveryClient()
            }
        }
    }

    /// Keeps every connection open, public or scoped: a heartbeat is not an update.
    /// This is the only scope-bypassing fan-out; updates must go through `send(_:to:)`.
    private func sendHeartbeatToEveryClient() {
        for client in clients.values {
            client.continuation.yield(LiveEvent.heartbeat.bytes)
        }
    }

    private func stopHeartbeat() {
        heartbeatTask?.cancel()
        heartbeatTask = nil
    }
}
