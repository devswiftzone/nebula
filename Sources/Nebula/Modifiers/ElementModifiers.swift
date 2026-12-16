/// Traits that give elements their element-specific modifiers, so that, for
/// example, `.href(_:)` exists on ``A`` and ``Link`` but not on ``Div``.
public enum HTMLTrait {
    public protocol Href: HTMLTagDefinition {}
    public protocol Src: HTMLTagDefinition {}
    public protocol Alt: HTMLTagDefinition {}
    public protocol Rel: HTMLTagDefinition {}
    public protocol Target: HTMLTagDefinition {}
    public protocol Dimensions: HTMLTagDefinition {}
    public protocol TypeAttribute: HTMLTagDefinition {}
    public protocol Name: HTMLTagDefinition {}
    public protocol Value: HTMLTagDefinition {}
    public protocol Disabled: HTMLTagDefinition {}
    public protocol Required: HTMLTagDefinition {}
    public protocol TextInput: HTMLTagDefinition {}
    public protocol Checkable: HTMLTagDefinition {}
    public protocol Selectable: HTMLTagDefinition {}
    public protocol NumericRange: HTMLTagDefinition {}
    public protocol FormSubmission: HTMLTagDefinition {}
    public protocol LabelFor: HTMLTagDefinition {}
    public protocol TableCell: HTMLTagDefinition {}
    public protocol Openable: HTMLTagDefinition {}
    public protocol ScriptLoading: HTMLTagDefinition {}
    public protocol MetaContent: HTMLTagDefinition {}
    public protocol DateTime: HTMLTagDefinition {}
}

extension AttributedHTML where Tag: HTMLTrait.Href {
    /// Sets the `href` attribute, the URL the element points to.
    public func href(_ url: String) -> Self { attribute("href", url) }
}

extension AttributedHTML where Tag: HTMLTrait.Src {
    /// Sets the `src` attribute, the URL of the resource to load.
    public func src(_ url: String) -> Self { attribute("src", url) }
}

extension AttributedHTML where Tag: HTMLTrait.Alt {
    /// Sets the `alt` attribute, the text that replaces an image.
    public func alt(_ text: String) -> Self { attribute("alt", text) }
}

extension AttributedHTML where Tag: HTMLTrait.Rel {
    /// Sets the `rel` attribute, such as `stylesheet` or `noopener`.
    public func rel(_ relationship: String) -> Self { attribute("rel", relationship) }
}

extension AttributedHTML where Tag: HTMLTrait.Target {
    /// Sets the `target` attribute, such as `_blank`.
    public func target(_ target: String) -> Self { attribute("target", target) }
}

extension AttributedHTML where Tag: HTMLTrait.Dimensions {
    /// Sets the `width` attribute, in pixels.
    public func width(_ pixels: Int) -> Self { attribute("width", String(pixels)) }
    /// Sets the `height` attribute, in pixels.
    public func height(_ pixels: Int) -> Self { attribute("height", String(pixels)) }
}

extension AttributedHTML where Tag: HTMLTrait.TypeAttribute {
    /// Sets the `type` attribute, such as `submit` on a button or `email` on an input.
    public func type(_ type: String) -> Self { attribute("type", type) }
}

extension AttributedHTML where Tag: HTMLTrait.Name {
    /// Sets the `name` attribute.
    public func name(_ name: String) -> Self { attribute("name", name) }
}

extension AttributedHTML where Tag: HTMLTrait.Value {
    /// Sets the `value` attribute.
    public func value(_ value: String) -> Self { attribute("value", value) }
}

extension AttributedHTML where Tag: HTMLTrait.Disabled {
    /// Adds or removes the `disabled` attribute.
    public func disabled(_ isDisabled: Bool = true) -> Self { flag("disabled", isDisabled) }
}

extension AttributedHTML where Tag: HTMLTrait.Required {
    /// Adds or removes the `required` attribute.
    public func required(_ isRequired: Bool = true) -> Self { flag("required", isRequired) }
}

extension AttributedHTML where Tag: HTMLTrait.TextInput {
    /// Sets the `placeholder` attribute.
    public func placeholder(_ text: String) -> Self { attribute("placeholder", text) }
    /// Adds or removes the `readonly` attribute.
    public func readOnly(_ isReadOnly: Bool = true) -> Self { flag("readonly", isReadOnly) }
    /// Sets the `autocomplete` attribute, such as `email` or `off`.
    public func autocomplete(_ value: String) -> Self { attribute("autocomplete", value) }
    /// Adds or removes the `autofocus` attribute.
    public func autofocus(_ isOn: Bool = true) -> Self { flag("autofocus", isOn) }
    /// Sets the `minlength` attribute.
    public func minLength(_ length: Int) -> Self { attribute("minlength", String(length)) }
    /// Sets the `maxlength` attribute.
    public func maxLength(_ length: Int) -> Self { attribute("maxlength", String(length)) }
}

extension AttributedHTML where Tag == Tags.input {
    /// Sets the `pattern` attribute, a regular expression the value must match.
    public func pattern(_ regex: String) -> Self { attribute("pattern", regex) }
}

extension AttributedHTML where Tag == Tags.textarea {
    /// Sets the `rows` attribute.
    public func rows(_ rows: Int) -> Self { attribute("rows", String(rows)) }
}

extension AttributedHTML where Tag: HTMLTrait.Checkable {
    /// Adds or removes the `checked` attribute.
    public func checked(_ isChecked: Bool = true) -> Self { flag("checked", isChecked) }
}

extension AttributedHTML where Tag: HTMLTrait.Selectable {
    /// Adds or removes the `selected` attribute.
    public func selected(_ isSelected: Bool = true) -> Self { flag("selected", isSelected) }
}

extension AttributedHTML where Tag: HTMLTrait.NumericRange {
    /// Sets the `min` attribute.
    public func min(_ value: String) -> Self { attribute("min", value) }
    /// Sets the `max` attribute.
    public func max(_ value: String) -> Self { attribute("max", value) }
    /// Sets the `step` attribute.
    public func step(_ value: String) -> Self { attribute("step", value) }
}

/// The HTTP method of a ``Form``.
public enum FormMethod: String, Sendable {
    case get, post, dialog
}

extension AttributedHTML where Tag: HTMLTrait.FormSubmission {
    /// Sets the `action` attribute, the URL the form is sent to.
    public func action(_ url: String) -> Self { attribute("action", url) }
    /// Sets the `method` attribute.
    public func method(_ method: FormMethod) -> Self { attribute("method", method.rawValue) }
    /// Sets the `enctype` attribute, such as `multipart/form-data`.
    public func encodingType(_ type: String) -> Self { attribute("enctype", type) }
    /// Adds or removes the `novalidate` attribute.
    public func noValidate(_ isOn: Bool = true) -> Self { flag("novalidate", isOn) }
}

extension AttributedHTML where Tag: HTMLTrait.LabelFor {
    /// Sets the `for` attribute, the `id` of the control this element describes.
    public func `for`(_ id: String) -> Self { attribute("for", id) }
}

extension AttributedHTML where Tag: HTMLTrait.TableCell {
    /// Sets the `colspan` attribute.
    public func colSpan(_ columns: Int) -> Self { attribute("colspan", String(columns)) }
    /// Sets the `rowspan` attribute.
    public func rowSpan(_ rows: Int) -> Self { attribute("rowspan", String(rows)) }
}

extension AttributedHTML where Tag: HTMLTrait.Openable {
    /// Adds or removes the `open` attribute.
    public func open(_ isOpen: Bool = true) -> Self { flag("open", isOpen) }
}

extension AttributedHTML where Tag: HTMLTrait.ScriptLoading {
    /// Adds or removes the `defer` attribute.
    public func `defer`(_ isOn: Bool = true) -> Self { flag("defer", isOn) }
    /// Adds or removes the `async` attribute.
    public func async(_ isOn: Bool = true) -> Self { flag("async", isOn) }
    /// Sets the `integrity` attribute, a hash the browser checks the script against.
    public func integrity(_ hash: String) -> Self { attribute("integrity", hash) }
    /// Sets the `crossorigin` attribute.
    public func crossOrigin(_ value: String = "anonymous") -> Self { attribute("crossorigin", value) }
}

extension AttributedHTML where Tag: HTMLTrait.MetaContent {
    /// Sets the `content` attribute.
    public func content(_ content: String) -> Self { attribute("content", content) }
    /// Sets the `charset` attribute.
    public func charset(_ charset: String) -> Self { attribute("charset", charset) }
    /// Sets the `property` attribute, used by Open Graph.
    public func property(_ property: String) -> Self { attribute("property", property) }
}

extension AttributedHTML where Tag: HTMLTrait.DateTime {
    /// Sets the `datetime` attribute, a machine-readable date.
    public func dateTime(_ value: String) -> Self { attribute("datetime", value) }
}
