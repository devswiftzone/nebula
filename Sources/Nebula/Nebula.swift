import Foundation

public struct Nebula {
    public static let version = "1.0.0"

    @MainActor
    public static func initialize() {
        registerExampleComponents()
    }

    @MainActor
    public static func render(_ template: String, context: [String: Any] = [:]) throws -> String {
        let renderer = TemplateRenderer()
        return try renderer.render(template, context: context)
    }
}
