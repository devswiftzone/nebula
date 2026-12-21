import Nebula

/// The htmx, htmx SSE extension, Alpine.js and Nebula scripts Nebula embeds, ready for a server to send.
///
/// The scripts are compiled into the binary, so a deployment needs no resource
/// files. NebulaVapor and NebulaHummingbird serve them for you; use this module
/// directly only to serve them from another framework.
public enum NebulaAssets {
    /// A script and what a server needs to send it.
    public struct Asset: Sendable {
        /// The file name, which holds the version, such as `htmx-2.0.11.min.js`.
        public let fileName: String
        /// The value of the `Content-Type` header.
        public let contentType: String
        /// The script's UTF-8 bytes.
        public let bytes: [UInt8]
    }

    /// The `Content-Type` of the scripts.
    public static let javaScriptContentType = "text/javascript; charset=utf-8"

    /// The value of the `Cache-Control` header for the scripts. Their names hold
    /// their versions, so browsers can keep them forever.
    public static let cacheControl = "public, max-age=31536000, immutable"

    /// htmx.
    public static let htmx = Asset(
        fileName: HTMXScript.fileName,
        contentType: javaScriptContentType,
        bytes: Array(htmxSource.utf8)
    )

    /// htmx's server-sent events extension, which `Live` regions use.
    public static let htmxSSE = Asset(
        fileName: HTMXSSEScript.fileName,
        contentType: javaScriptContentType,
        bytes: Array(htmxSSESource.utf8)
    )

    /// Alpine.js.
    public static let alpine = Asset(
        fileName: AlpineScript.fileName,
        contentType: javaScriptContentType,
        bytes: Array(alpineSource.utf8)
    )

    /// Nebula's own script, which keeps the CSS rules of htmx and Live fragments in `<head>`.
    public static let nebulaRuntime = Asset(
        fileName: NebulaRuntimeScript.fileName,
        contentType: javaScriptContentType,
        bytes: Array(nebulaRuntimeSource.utf8)
    )

    /// Nebula's dev reload script, which refreshes the page when the server restarts.
    public static let nebulaDevReload = Asset(
        fileName: DevReloadScript.fileName,
        contentType: javaScriptContentType,
        bytes: Array(nebulaDevReloadSource.utf8)
    )

    /// All the embedded scripts.
    public static let all = [htmx, htmxSSE, alpine, nebulaRuntime, nebulaDevReload]

    /// The script with this file name, or `nil` if there is none.
    public static func asset(named fileName: String) -> Asset? {
        all.first { $0.fileName == fileName }
    }
}
