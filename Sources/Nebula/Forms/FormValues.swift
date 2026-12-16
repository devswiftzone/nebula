/// The values of a submitted form, by field name.
///
/// The server integrations read them from a request: `try await req.formValues()`
/// with NebulaVapor, `try await request.formValues(context: context)` with
/// NebulaHummingbird.
public struct FormValues: Sendable, Equatable, ExpressibleByDictionaryLiteral {
    /// The values, by field name.
    public private(set) var all: [String: String]

    /// Creates form values from a dictionary.
    public init(_ values: [String: String] = [:]) {
        all = values
    }

    /// Creates form values from a dictionary literal.
    public init(dictionaryLiteral elements: (String, String)...) {
        self.init(Dictionary(elements, uniquingKeysWith: { _, last in last }))
    }

    /// The value of the field named `name`, or `nil` if it was not sent.
    public subscript(name: String) -> String? {
        get { all[name] }
        set { all[name] = newValue }
    }

    /// The value of the field named `name`, converted to `type`, or `nil` if it
    /// was not sent or does not convert.
    public func value<Value: LosslessStringConvertible>(_ name: String, as type: Value.Type) -> Value? {
        all[name].flatMap(Value.init)
    }
}
