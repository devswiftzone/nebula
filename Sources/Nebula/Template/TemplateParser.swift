import Foundation

public struct TemplateParser {
    private let componentPattern = #"<(\w+)([^>]*)/?>"#
    private let selfClosingPattern = #"<(\w+)([^>]*)/>"#
    private let openTagPattern = #"<(\w+)([^>]*)>"#
    private let closeTagPattern = #"</(\w+)>"#

    public init() {}

    @MainActor
    public func parse(_ template: String) throws -> ParsedTemplate {
        var parsedTemplate = ParsedTemplate(originalTemplate: template)

        let regex = try NSRegularExpression(pattern: componentPattern, options: [])
        let matches = regex.matches(in: template, options: [], range: NSRange(location: 0, length: template.count))

        for match in matches.reversed() {
            let fullRange = match.range
            let componentNameRange = match.range(at: 1)
            let attributesRange = match.range(at: 2)

            let componentName = String(template[Range(componentNameRange, in: template)!])

            // Only process if it's a registered component (starts with uppercase)
            // This helps distinguish between HTML tags (lowercase) and components (uppercase)
            guard componentName.first?.isUppercase == true,
                  ComponentRegistry.component(named: componentName) != nil else {
                continue
            }

            let attributesString = attributesRange.location != NSNotFound ?
                String(template[Range(attributesRange, in: template)!]) : ""

            let attributes = parseAttributes(attributesString)
            let isSelfClosing = template[Range(fullRange, in: template)!].hasSuffix("/>")

            var content = ""
            var endRange = fullRange

            if !isSelfClosing {
                let afterTag = fullRange.upperBound
                let closeTag = "</\(componentName)>"

                if let closeRange = template.range(of: closeTag,
                                                 range: Range(NSRange(location: afterTag,
                                                                    length: template.count - afterTag),
                                                            in: template)) {
                    content = String(template[Range(NSRange(location: afterTag,
                                                          length: closeRange.lowerBound.utf16Offset(in: template) - afterTag),
                                                  in: template)!])
                    endRange = NSRange(location: fullRange.location,
                                     length: closeRange.upperBound.utf16Offset(in: template) - fullRange.location)
                }
            }

            let componentCall = ComponentCall(
                name: componentName,
                props: attributes,
                content: content,
                range: endRange
            )

            parsedTemplate.componentCalls.insert(componentCall, at: 0)
        }

        return parsedTemplate
    }

    private func parseAttributes(_ attributesString: String) -> [String: Any] {
        var attributes: [String: Any] = [:]

        let attributePattern = #"(\w+)=["']([^"']*)["']"#
        let regex = try! NSRegularExpression(pattern: attributePattern, options: [])
        let matches = regex.matches(in: attributesString, options: [],
                                  range: NSRange(location: 0, length: attributesString.count))

        for match in matches {
            let keyRange = match.range(at: 1)
            let valueRange = match.range(at: 2)

            let key = String(attributesString[Range(keyRange, in: attributesString)!])
            let value = String(attributesString[Range(valueRange, in: attributesString)!])

            attributes[key] = value
        }

        return attributes
    }
}

public struct ParsedTemplate {
    public let originalTemplate: String
    public var componentCalls: [ComponentCall] = []

    public init(originalTemplate: String) {
        self.originalTemplate = originalTemplate
    }
}

public struct ComponentCall {
    public let name: String
    public let props: [String: Any]
    public let content: String
    public let range: NSRange

    public init(name: String, props: [String: Any], content: String, range: NSRange) {
        self.name = name
        self.props = props
        self.content = content
        self.range = range
    }
}