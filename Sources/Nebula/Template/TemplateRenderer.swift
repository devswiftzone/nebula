import Foundation

public struct TemplateRenderer {
    private let parser = TemplateParser()

    public init() {}

    @MainActor
    public func render(_ template: String, context: [String: Any] = [:]) throws -> String {
        let parsedTemplate = try parser.parse(template)
        var result = parsedTemplate.originalTemplate

        // Process component calls from last to first to maintain string indices
        for componentCall in parsedTemplate.componentCalls {
            guard let componentType = ComponentRegistry.component(named: componentCall.name) else {
                throw TemplateError.componentNotFound(componentCall.name)
            }

            let component = componentType.init()

            // Merge context with component props
            var mergedProps = context
            for (key, value) in componentCall.props {
                mergedProps[key] = value
            }

            // Add content as a special prop if it exists
            if !componentCall.content.isEmpty {
                mergedProps["content"] = componentCall.content
            }

            let renderedComponent = component.render(props: mergedProps)

            // Replace the component call with the rendered content
            let range = Range(componentCall.range, in: result)!
            result.replaceSubrange(range, with: renderedComponent)
        }

        return result
    }
}

public enum TemplateError: Error, CustomStringConvertible {
    case componentNotFound(String)
    case parseError(String)

    public var description: String {
        switch self {
        case .componentNotFound(let name):
            return "Component '\(name)' not found"
        case .parseError(let message):
            return "Parse error: \(message)"
        }
    }
}