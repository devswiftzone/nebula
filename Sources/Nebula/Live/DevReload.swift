// Dev reload: the browser refreshes the page when the server restarts, as during a
// watch-build-restart loop. The page keeps a server-sent events connection open;
// when the server stops, the browser reconnects by itself, and the new server
// answers with a different boot ID, so the page reloads.

/// Refreshes open pages when the server restarts, for development.
///
/// Serve it, in development only, with `app.serveDevReload()` (NebulaVapor) or
/// `router.serveDevReload()` (NebulaHummingbird), and put ``DevReloadScript`` in
/// the page's `<head>`:
///
/// ```swift
/// if app.environment == .development {
///     app.serveDevReload()
/// }
/// ```
///
/// Each connection receives this process's ``bootID`` as soon as it opens, and
/// stays open. When the process stops, the browser reconnects every
/// ``retry`` until a server answers; a different boot ID means a new process, and
/// the page reloads. A dropped connection to the same process does not reload.
public struct DevReload: Sendable {
    /// The instance `serveDevReload()` uses when you pass none, with a boot ID
    /// chosen when the process starts.
    public static let shared = DevReload()

    /// The path the integrations serve dev reload at, and ``DevReloadScript``
    /// connects to, by default.
    public static let defaultPath = "/_nebula/dev-reload"

    /// The name of the event that carries the boot ID.
    public static let eventName = "nebula-boot"

    /// The ID of this server process. Pages reload when it changes.
    public let bootID: String

    /// How long the browser waits before reconnecting after the server stops.
    public let retry: Duration

    /// The connections, closed when the server shuts down.
    public let hub: LiveHub

    /// Creates a dev reload with `bootID`, random by default.
    public init(
        bootID: String = DevReload.randomBootID(),
        retry: Duration = .milliseconds(250),
        hub: LiveHub = LiveHub()
    ) {
        self.bootID = String(bootID.unicodeScalars.filter { $0 != "\n" && $0 != "\r" })
        self.retry = retry
        self.hub = hub
    }

    /// The event every connection receives first: the reconnection delay and the boot ID.
    public var event: LiveEvent {
        let (seconds, attoseconds) = retry.components
        let milliseconds = max(0, seconds * 1000 + attoseconds / 1_000_000_000_000_000)
        return LiveEvent(raw: "retry: \(milliseconds)\nevent: \(Self.eventName)\ndata: \(bootID)\n\n")
    }

    /// Connects a client. The server writes every element of the stream to the
    /// client's response.
    ///
    /// You only call it when you integrate a server that Nebula does not support.
    public func connect() async -> AsyncStream<[UInt8]> {
        await hub.connect(scope: nil, first: event)
    }

    /// A random ID, without Foundation.
    public static func randomBootID() -> String {
        String(UInt64.random(in: .min ... .max), radix: 36)
    }
}
