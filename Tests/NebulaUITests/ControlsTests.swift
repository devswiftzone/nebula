import NebulaUI
import Testing

private let setFlag = Action("flag.set", input: Bool.self) { _, _ in }
private let setVolume = Action("volume.set", input: Double.self) { _, _ in }
private let setSize = Action("size.set", input: Int.self) { _, _ in }
private let setTheme = Action("theme.set", input: String.self) { _, _ in }
private let themes = [PickerOption("Light", value: "light"), PickerOption("Dark <d>", value: "dark")]

private func vals(_ value: String) -> String {
    #"hx-vals="{&quot;value&quot;:&quot;\#(value)&quot;}""#
}

@Suite struct ControlsTests {
    @Test func togglesSendTheirNewValue() {
        let on = Toggle("Wi-Fi", isOn: true, action: setFlag).render()
        #expect(on.hasPrefix("<style data-nebula-styles>"))
        #expect(on.contains(#"<button type="button" role="switch" aria-checked="true" aria-label="Wi-Fi""#))
        #expect(on.contains(":focus-visible{outline:2px solid var(--nebula-tint, #007aff) !important;"))
        #expect(on.contains(#"hx-post="/_nebula/actions/flag.set" hx-trigger="click" hx-swap="none""#))
        #expect(on.contains(vals("false")))
        #expect(on.contains("left: 20px") && on.contains("background-color: var(--nebula-tint, #007aff)"))

        let off = Toggle("Wi-Fi", isOn: false, action: setFlag).disabled().render()
        #expect(off.contains(#"aria-checked="false""#) && off.contains(vals("true")))
        #expect(off.contains("left: 2px") && off.contains(" disabled") && off.contains("opacity: 0.5"))
    }

    @Test func togglesInFormsAreCheckboxes() {
        #expect(
            Toggle("Remember me", isOn: true, name: "remember").render()
                == #"<label style="display: inline-flex; align-items: center; gap: 8px">"#
                + #"<input type="checkbox" name="remember" value="true" checked "#
                + #"style="width: 18px; height: 18px; accent-color: var(--nebula-tint, #007aff)">"#
                + "<span>Remember me</span></label>"
        )
    }

    @Test func slidersPostTheirOwnValue() {
        let html = Slider("Volume", value: 130, in: 0...100, step: 5, action: setVolume).render()
        #expect(
            html.contains(
                #"<input type="range" name="value" min="0" max="100" step="5" value="100" "#
                    + #"style="width: 100%; accent-color: var(--nebula-tint, #007aff)" class="n-"#
            )
        )
        #expect(html.contains(#"hx-post="/_nebula/actions/volume.set" hx-trigger="change" hx-swap="none">"#))
        #expect(html.contains("<span>Volume</span>"))

        let hidden = Slider("Volume", value: 0.5, name: "volume").labelsHidden().render()
        #expect(!hidden.contains("<span>") && hidden.contains(#"aria-label="Volume""#))
        #expect(hidden.contains(#"name="volume" min="0" max="1" step="any" value="0.5""#))
        #expect(!hidden.contains("hx-post"))
    }

    @Test func steppersStopAtTheEnds() {
        let html = Stepper("Size", value: 12, in: 12...24, step: 2, action: setSize).render()
        #expect(html.contains(#"<div role="group" aria-label="Size""#))
        #expect(html.contains(#"aria-label="Decrease" hx-post="/_nebula/actions/size.set""#))
        #expect(html.contains(vals("12") + " disabled"))
        #expect(html.contains(vals("14") + #" style=""#))
        #expect(html.contains(#"<span aria-live="polite""#) && html.contains(">12</span>"))

        let top = Stepper("Size", value: 23, in: 12...24, step: 2, action: setSize).render()
        #expect(top.contains(vals("21")) && top.contains(vals("24") + #" style=""#))  // clamped to the top
        let atTop = Stepper("Size", value: 24, in: 12...24, step: 2, action: setSize).render()
        #expect(atTop.contains(vals("24") + " disabled"))
        // No overflow at the ends of Int.
        #expect(Stepper("Big", value: Int.max, action: setSize).render().contains(vals(String(Int.max))))
    }

    @Test func steppersInFormsAreNumberInputs() {
        let html = Stepper("Quantity", value: 2, in: 1...9, name: "quantity").render()
        #expect(html.contains(#"<input type="number" name="quantity" value="2" step="1" min="1" max="9""#))
        #expect(!Stepper("Any", value: 0, name: "n").render().contains("min="))
    }

    @Test func pickers() {
        let menu = Picker("Theme", selection: "dark", options: themes, action: setTheme).render()
        #expect(
            menu.contains(
                #"<option value="light">Light</option><option value="dark" selected>Dark &lt;d&gt;</option>"#
            )
        )
        #expect(menu.contains(#"<select name="value""#) && menu.contains(#"hx-trigger="change""#))

        let segmented = Picker("Theme", selection: "light", options: themes, action: setTheme)
            .pickerStyle(.segmented).render()
        #expect(segmented.contains(#"<div role="radiogroup" aria-label="Theme""#))
        #expect(segmented.contains(#"role="radio" aria-checked="true""#))
        #expect(segmented.contains(vals("light")) && segmented.contains(vals("dark")))
        #expect(segmented.contains("background-color: light-dark(#ffffff, #636366)"))

        let radios = Picker("Theme", selection: "dark", options: themes, name: "theme").pickerStyle(.radioGroup)
            .render()
        #expect(radios.hasPrefix("<fieldset") && radios.contains("<legend"))
        #expect(radios.contains(#"<input type="radio" name="theme" value="dark" checked"#))
        #expect(!radios.contains("hx-post"))
        // Without an action, segmented falls back to radio buttons.
        #expect(
            Picker("Theme", selection: nil, options: themes, name: "theme").pickerStyle(.segmented).render()
                .hasPrefix("<fieldset")
        )
    }

    @Test func progress() {
        let html = ProgressView("Upload", value: 3, total: 9).render()
        #expect(html.contains(#"role="progressbar""#))
        #expect(html.contains(#"aria-label="Upload" aria-valuemin="0" aria-valuemax="9" aria-valuenow="3""#))
        #expect(html.contains("width: 33.3%"))
        #expect(ProgressView(value: 2).render().contains("width: 100%; height: 100%; background-color"))

        let busy = ProgressView().render()
        #expect(busy.contains(#"class="nebula-progress-indeterminate""#) && !busy.contains("aria-valuenow"))
        #expect(UIStyles.css.contains("@keyframes nebula-progress"))
    }

    @Test func disclosureGroupsAndMenus() {
        #expect(
            DisclosureGroup("More", isExpanded: true) { P("Hidden") }.render()
                == #"<details open><summary style="cursor: pointer; font-weight: 600">More</summary>"#
                + #"<div style="padding-top: 8px"><p>Hidden</p></div></details>"#
        )
        #expect(!DisclosureGroup("More") { P("x") }.render().contains("open"))

        let menu = Menu("Options") { Button("Rename") }.render()
        #expect(menu.contains(#"<div x-data="{ nebulaMenu: false }" x-on:keydown.escape="nebulaMenu = false""#))
        #expect(menu.contains(#"aria-haspopup="menu" x-bind:aria-expanded="nebulaMenu""#))
        #expect(menu.contains(#"role="menu" x-show="nebulaMenu" x-transition x-cloak x-on:click.outside"#))
        #expect(menu.contains("<button>Rename</button>"))
    }

    @Test func buttonStylesAndTint() {
        let prominent = Button("Save").buttonStyle(.borderedProminent).render()
        #expect(prominent.contains("background-color: var(--nebula-tint, #007aff); color: #ffffff"))
        #expect(prominent.contains("brightness(1.1)"))
        #expect(!Button("Save").buttonStyle(.plain).render().contains("x-data"))
        #expect(A("Docs").href("/docs").buttonStyle(.bordered).render().contains("text-decoration: none"))

        #expect(P("x").tint(.red).render() == #"<p style="--nebula-tint: #ff3b30">x</p>"#)
        #expect(Badge().tint(.red).render().hasPrefix(#"<div style="display: contents; --nebula-tint: #ff3b30">"#))
        #expect(Button("?").help("Explains it").render() == #"<button title="Explains it">?</button>"#)
    }

    @Test func textFieldStyles() {
        let field = FormField("born", label: "Born", kind: .date)
        let html = TextField(field).textFieldStyle(.roundedBorder).attribute("autocomplete", "bday", on: .input)
            .render()
        #expect(html.hasPrefix(#"<div class="nebula-field" style="display: flex; flex-direction: column; gap: 4px">"#))
        #expect(html.contains(#"<label for="field-born" style="font-weight: 500">Born</label>"#))
        #expect(html.contains(#"autocomplete="bday" type="date">"#))

        let invalid = FormValidation(["born": ""], fields: [FormField("born", label: "Born", rules: [.required])])
        let errors = TextField(FormField("born", label: "Born", rules: [.required]), invalid)
            .errorStyle { $0.foregroundStyle(.red) }.render()
        #expect(errors.contains(#"role="alert" style="color: #ff3b30""#))
    }
}

private struct Badge: HTML {
    var body: some HTML { Span("New") }
}
