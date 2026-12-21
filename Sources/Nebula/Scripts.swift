/// The `<script>` tag that loads htmx, from the copy Nebula embeds.
///
/// Put it in a page's `<head>`. Your server must serve the scripts: call
/// `app.serveNebulaScripts()` with NebulaVapor, or `router.serveNebulaScripts()`
/// with NebulaHummingbird, using the same `basePath`.
public struct HTMXScript: HTML, Sendable {
    /// The URL path the scripts are served under.
    public var basePath: String

    /// The script's file name. It holds the version, so browsers can cache it forever.
    public static var fileName: String { "htmx-\(version).min.js" }

    /// Creates the tag, for scripts served under `basePath`.
    public init(basePath: String = NebulaScripts.defaultBasePath) {
        self.basePath = basePath
    }

    public var body: some HTML {
        Script().src(NebulaScripts.path(basePath, Self.fileName))
    }
}

/// The `<script>` tag that loads htmx's server-sent events extension, from the
/// copy Nebula embeds. ``Live`` regions need it.
///
/// Put it after ``HTMXScript``. Your server must serve the scripts, as for ``HTMXScript``.
public struct HTMXSSEScript: HTML, Sendable {
    /// The URL path the scripts are served under.
    public var basePath: String

    /// The script's file name. It holds the version, so browsers can cache it forever.
    public static var fileName: String { "htmx-ext-sse-\(version).min.js" }

    /// Creates the tag, for scripts served under `basePath`.
    public init(basePath: String = NebulaScripts.defaultBasePath) {
        self.basePath = basePath
    }

    public var body: some HTML {
        Script().src(NebulaScripts.path(basePath, Self.fileName))
    }
}

/// The `<script>` tag that loads Alpine.js, from the copy Nebula embeds, and the
/// CSS that makes `x-cloak` work.
///
/// Put it in a page's `<head>`. Your server must serve the scripts, as for ``HTMXScript``.
public struct AlpineScript: HTML, Sendable {
    /// The URL path the scripts are served under.
    public var basePath: String

    /// The script's file name. It holds the version, so browsers can cache it forever.
    public static var fileName: String { "alpine-\(version).min.js" }

    /// Creates the tag, for scripts served under `basePath`.
    public init(basePath: String = NebulaScripts.defaultBasePath) {
        self.basePath = basePath
    }

    public var body: some HTML {
        Style { RawHTML("[x-cloak]{display:none !important}") }
        Script().src(NebulaScripts.path(basePath, Self.fileName)).defer()
    }
}

/// The `<script>` tag that loads Nebula's own small script, which moves the CSS
/// rules that htmx and ``Live`` fragments carry into the page's `<head>`, once each.
///
/// ``NebulaScripts`` includes it. Your server must serve the scripts, as for ``HTMXScript``.
public struct NebulaRuntimeScript: HTML, Sendable {
    /// The revision of the script, changed whenever the script changes.
    public static let version = "2"

    /// The URL path the scripts are served under.
    public var basePath: String

    /// The script's file name. It holds the revision, so browsers can cache it forever.
    public static var fileName: String { "nebula-runtime-\(version).js" }

    /// Creates the tag, for scripts served under `basePath`.
    public init(basePath: String = NebulaScripts.defaultBasePath) {
        self.basePath = basePath
    }

    public var body: some HTML {
        Script().src(NebulaScripts.path(basePath, Self.fileName)).defer()
    }
}

/// htmx, its server-sent events extension, Alpine.js and Nebula's own script:
/// ``HTMXScript``, ``HTMXSSEScript``, ``AlpineScript`` and ``NebulaRuntimeScript``,
/// and the htmx configuration that shows
/// validation errors (``HTMXValidationErrorConfig``).
public struct NebulaScripts: HTML, Sendable {
    /// The path the Vapor and Hummingbird integrations serve the scripts under by default.
    public static let defaultBasePath = "/_nebula"

    /// The URL path the scripts are served under.
    public var basePath: String

    /// Whether htmx shows responses with status 422, which forms use for validation
    /// errors. See ``HTMXValidationErrorConfig``.
    public var swapsValidationErrors: Bool

    /// Creates the tags, for scripts served under `basePath`.
    public init(basePath: String = NebulaScripts.defaultBasePath, swapsValidationErrors: Bool = true) {
        self.basePath = basePath
        self.swapsValidationErrors = swapsValidationErrors
    }

    public var body: some HTML {
        if swapsValidationErrors {
            HTMXValidationErrorConfig()
        }
        HTMXScript(basePath: basePath)
        HTMXSSEScript(basePath: basePath)
        AlpineScript(basePath: basePath)
        NebulaRuntimeScript(basePath: basePath)
    }

    static func path(_ basePath: String, _ fileName: String) -> String {
        basePath.hasSuffix("/") ? basePath + fileName : basePath + "/" + fileName
    }
}

/// The `<script>` tag that refreshes the page when the server restarts, for
/// development. See ``DevReload``.
///
/// Put it in the page's `<head>`, in development builds only:
///
/// ```swift
/// #if DEBUG
/// DevReloadScript()
/// #endif
/// ```
///
/// Your server must serve the scripts, as for ``HTMXScript``, and dev reload at
/// `path`. Without the route the script stops after one failed connection.
public struct DevReloadScript: HTML, Sendable {
    /// The revision of the script, changed whenever the script changes.
    public static let version = "1"

    /// The URL path the scripts are served under.
    public var basePath: String

    /// The path the server serves dev reload at.
    public var path: String

    /// The script's file name. It holds the revision, so browsers can cache it forever.
    public static var fileName: String { "nebula-dev-reload-\(version).js" }

    /// Creates the tag, for scripts served under `basePath` and dev reload served at `path`.
    public init(basePath: String = NebulaScripts.defaultBasePath, path: String = DevReload.defaultPath) {
        self.basePath = basePath
        self.path = path
    }

    public var body: some HTML {
        Script().src(NebulaScripts.path(basePath, Self.fileName)).attribute("data-path", path)
    }
}
