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

/// htmx, its server-sent events extension and Alpine.js: ``HTMXScript``,
/// ``HTMXSSEScript`` and ``AlpineScript``, and the htmx configuration that shows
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
    }

    static func path(_ basePath: String, _ fileName: String) -> String {
        basePath.hasSuffix("/") ? basePath + fileName : basePath + "/" + fileName
    }
}
