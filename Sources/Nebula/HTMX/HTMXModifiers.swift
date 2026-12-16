// Modifiers for htmx's attributes. See https://htmx.org/reference/.

extension AttributedHTML {
    /// Sets any htmx attribute: `.hx("history", "false")` sets `hx-history="false"`.
    public func hx(_ name: String, _ value: String) -> Self {
        attribute("hx-" + name, value)
    }

    /// Sends a GET request to `url`.
    public func hxGet(_ url: String) -> Self { hx("get", url) }
    /// Sends a POST request to `url`.
    public func hxPost(_ url: String) -> Self { hx("post", url) }
    /// Sends a PUT request to `url`.
    public func hxPut(_ url: String) -> Self { hx("put", url) }
    /// Sends a PATCH request to `url`.
    public func hxPatch(_ url: String) -> Self { hx("patch", url) }
    /// Sends a DELETE request to `url`.
    public func hxDelete(_ url: String) -> Self { hx("delete", url) }

    /// Sets the element the response goes into.
    public func hxTarget(_ target: HXTarget) -> Self { hx("target", target.description) }
    /// Sets how the response goes into the target.
    public func hxSwap(_ swap: HXSwap) -> Self { hx("swap", swap.description) }
    /// Sets what sends the request. Several triggers are joined with commas.
    public func hxTrigger(_ triggers: HXTrigger...) -> Self {
        hx("trigger", triggers.map(\.description).joined(separator: ", "))
    }
    /// Takes only the part of the response that matches `selector`.
    public func hxSelect(_ selector: String) -> Self { hx("select", selector) }
    /// Swaps the elements of the response that match `selectors` into the page out of band.
    public func hxSelectOOB(_ selectors: String) -> Self { hx("select-oob", selectors) }
    /// Marks this element, in a response, to be swapped into the page by its `id`.
    public func hxSwapOOB(_ swap: HXSwap = "true") -> Self { hx("swap-oob", swap.description) }

    /// Pushes the request URL into the browser history.
    public func hxPushURL(_ isOn: Bool = true) -> Self { hx("push-url", String(isOn)) }
    /// Pushes `url` into the browser history.
    public func hxPushURL(_ url: String) -> Self { hx("push-url", url) }
    /// Replaces the current URL in the browser history with the request URL.
    public func hxReplaceURL(_ isOn: Bool = true) -> Self { hx("replace-url", String(isOn)) }
    /// Replaces the current URL in the browser history with `url`.
    public func hxReplaceURL(_ url: String) -> Self { hx("replace-url", url) }

    /// Adds values to the request, from a JSON object or a `js:` expression.
    public func hxVals(_ json: String) -> Self { hx("vals", json) }
    /// Adds these values to the request.
    public func hxVals(_ values: [String: String]) -> Self { hx("vals", jsonObject(values)) }
    /// Adds these headers to the request.
    public func hxHeaders(_ headers: [String: String]) -> Self { hx("headers", jsonObject(headers)) }
    /// Adds the values of the elements matching `selector` to the request.
    public func hxInclude(_ selector: String) -> Self { hx("include", selector) }
    /// Filters the parameters sent: `*`, `none`, `not a,b` or `a,b`.
    public func hxParams(_ params: String) -> Self { hx("params", params) }
    /// Sends the request as `multipart/form-data`, for file uploads.
    public func hxMultipart() -> Self { hx("encoding", "multipart/form-data") }

    /// Shows the element matching `selector` while the request is in flight.
    public func hxIndicator(_ selector: String) -> Self { hx("indicator", selector) }
    /// Disables the elements matching `selector` while the request is in flight.
    public func hxDisabledElement(_ selector: String) -> Self { hx("disabled-elt", selector) }
    /// Asks the user to confirm before sending the request.
    public func hxConfirm(_ message: String) -> Self { hx("confirm", message) }
    /// Asks the user for a value, sent in the `HX-Prompt` header.
    public func hxPrompt(_ message: String) -> Self { hx("prompt", message) }
    /// Coordinates requests between elements, such as `closest form:abort`.
    public func hxSync(_ strategy: String) -> Self { hx("sync", strategy) }

    /// Makes the links and forms inside this element use htmx.
    public func hxBoost(_ isOn: Bool = true) -> Self { hx("boost", String(isOn)) }
    /// Keeps this element unchanged across swaps. It needs an `id`.
    public func hxPreserve() -> Self { flag("hx-preserve") }
    /// Turns htmx off for this element and its children.
    public func hxDisable() -> Self { flag("hx-disable") }
    /// Stops children from inheriting these htmx attributes, or `*` for all.
    public func hxDisinherit(_ attributes: String = "*") -> Self { hx("disinherit", attributes) }
    /// Turns on htmx extensions, by name.
    public func hxExt(_ extensions: String...) -> Self {
        hx("ext", extensions.joined(separator: ","))
    }

    /// Runs `script` when `event` happens on the element.
    ///
    /// Use the DOM event name, such as `click`, or an htmx event with its `htmx:`
    /// prefix, such as `htmx:after-request`.
    public func hxOn(_ event: String, _ script: String) -> Self {
        attribute("hx-on:" + event, script)
    }
}
