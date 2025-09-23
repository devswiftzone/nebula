import Foundation

// Example Button Component
public class ButtonComponent: Component {
    public let name = "Button"

    public required init() {}

    public func render(props: [String : Any]) -> String {
        let text = props["text"] as? String ?? "Click me"
        let type = props["type"] as? String ?? "primary"
        let disabled = props["disabled"] as? String == "true"
        let content = props["content"] as? String ?? text

        let disabledAttr = disabled ? " disabled" : ""
        let className = "btn btn-\(type)"

        return """
        <button class="\(className)"\(disabledAttr)>\(content)</button>
        """
    }
}

// Example Card Component
public class CardComponent: Component {
    public let name = "Card"

    public required init() {}

    public func render(props: [String : Any]) -> String {
        let title = props["title"] as? String ?? ""
        let content = props["content"] as? String ?? ""

        let titleSection = title.isEmpty ? "" : "<h3 class=\"card-title\">\(title)</h3>"

        return """
        <div class="card">
            <div class="card-body">
                \(titleSection)
                <div class="card-content">
                    \(content)
                </div>
            </div>
        </div>
        """
    }
}

// Example Layout Component
public class LayoutComponent: Component {
    public let name = "Layout"

    public required init() {}

    public func render(props: [String : Any]) -> String {
        let title = props["title"] as? String ?? "My App"
        let content = props["content"] as? String ?? ""

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <title>\(title)</title>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <style>
                body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; margin: 0; padding: 20px; }
                .btn { padding: 8px 16px; border: none; border-radius: 4px; cursor: pointer; }
                .btn-primary { background: #007bff; color: white; }
                .btn-secondary { background: #6c757d; color: white; }
                .card { border: 1px solid #dee2e6; border-radius: 8px; margin: 16px 0; }
                .card-body { padding: 16px; }
                .card-title { margin: 0 0 12px 0; }
            </style>
        </head>
        <body>
            \(content)
        </body>
        </html>
        """
    }
}

// Auto-register all example components
@MainActor
public func registerExampleComponents() {
    ComponentRegistry.register(ButtonComponent.self)
    ComponentRegistry.register(CardComponent.self)
    ComponentRegistry.register(LayoutComponent.self)
}