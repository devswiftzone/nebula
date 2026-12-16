extension AttributedHTML {
    /// Sets an attribute. Leave `value` out for a boolean attribute.
    ///
    /// Use it for any attribute Nebula has no modifier for.
    public func attribute(_ name: String, _ value: String? = nil) -> Self {
        var copy = self
        copy.attributes.set(HTMLAttribute(name, value))
        return copy
    }

    /// Sets an attribute only when `condition` is true.
    public func attribute(_ name: String, _ value: String? = nil, when condition: Bool) -> Self {
        condition ? attribute(name, value) : self
    }

    /// Adds a boolean attribute when `isOn` is true, and removes it when false.
    public func flag(_ name: String, _ isOn: Bool = true) -> Self {
        var copy = self
        if isOn {
            copy.attributes.set(HTMLAttribute(name))
        } else {
            copy.attributes.remove(name)
        }
        return copy
    }

    /// Sets the `id` attribute.
    public func id(_ id: String) -> Self {
        attribute("id", id)
    }

    /// Adds CSS classes. Calling it again adds more rather than replacing them.
    public func `class`(_ classes: String) -> Self {
        attribute("class", classes)
    }

    /// Adds CSS classes only when `condition` is true.
    public func `class`(_ classes: String, when condition: Bool) -> Self {
        condition ? attribute("class", classes) : self
    }

    /// Adds inline CSS. Calling it again adds more declarations.
    public func style(_ css: String) -> Self {
        attribute("style", css)
    }

    /// Sets the `title` attribute, the tooltip text.
    public func title(_ title: String) -> Self {
        attribute("title", title)
    }

    /// Sets the `lang` attribute.
    public func lang(_ language: String) -> Self {
        attribute("lang", language)
    }

    /// Sets the `dir` attribute: `ltr`, `rtl` or `auto`.
    public func dir(_ direction: String) -> Self {
        attribute("dir", direction)
    }

    /// Sets the `role` attribute.
    public func role(_ role: String) -> Self {
        attribute("role", role)
    }

    /// Sets the `tabindex` attribute.
    public func tabIndex(_ index: Int) -> Self {
        attribute("tabindex", String(index))
    }

    /// Adds or removes the `hidden` attribute.
    public func hidden(_ isHidden: Bool = true) -> Self {
        flag("hidden", isHidden)
    }

    /// Sets a `data-*` attribute: `.data("user-id", "42")` sets `data-user-id="42"`.
    public func data(_ name: String, _ value: String) -> Self {
        attribute("data-" + name, value)
    }

    /// Sets an `aria-*` attribute: `.aria("label", "Close")` sets `aria-label="Close"`.
    public func aria(_ name: String, _ value: String) -> Self {
        attribute("aria-" + name, value)
    }
}
