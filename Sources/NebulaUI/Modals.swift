// Modals on the `<dialog>` element. A client state says whether the dialog is
// open; Alpine.js opens it with `showModal()`, so the browser traps focus, makes
// the rest of the page inert and closes it with Escape. Closing it any way sets
// the state back to false.

/// What a button in an alert does, for its look.
public enum ButtonRole: Sendable, Hashable {
    /// It deletes or loses something, and is red.
    case destructive
    /// It leaves things as they are.
    case cancel
}

/// A view with a modal dialog next to it, which `sheet`, `alert` and
/// `confirmationDialog` return.
public struct ModalPresentation<Base: HTML, Content: HTML>: HTML {
    var base: Base
    var dialog: Dialog<Content>

    public var body: some HTML {
        base
        dialog
    }
}

/// The dialog of a sheet or an alert, open while the client state `name` is true.
func modalDialog<Content: HTML>(_ name: String, role: String?, @HTMLBuilder content: () -> Content) -> Dialog<Content> {
    let name = clientName(name)
    var dialog = Dialog { content() }
        .attribute("x-effect", "\(name) ? ($el.open || $el.showModal()) : ($el.open && $el.close())")
        .attribute("x-on:close", "\(name) = false")
        .attribute("x-on:click.self", "\(name) = false")  // a click on the backdrop
        .uiStyle(
            UIStyle()
                .setting("padding", "0")
                .setting("margin", "auto")  // centered, even after a CSS reset such as Tailwind's
                .setting("border", "none")
                .cornerRadius(14)
                .setting("width", "min(32rem, calc(100vw - 32px))")
                .background(.tertiaryBackground)
                .foregroundStyle(.label)
                .shadow(color: Color.black.opacity(0.3), radius: 30, y: 10)
        )
        .style(when: .custom(selector: "::backdrop")) {
            $0.background(Color("rgb(0 0 0 / 0.4)")).setting("backdrop-filter", "blur(2px)")
        }
    if let role {
        dialog = dialog.role(role)
    }
    return dialog
}

extension HTML {
    /// Presents `content` in a modal sheet while the client state `name` is true.
    ///
    /// ```swift
    /// VStack {
    ///     Button("New note").presents("composing")
    /// }
    /// .sheet(isPresented: "composing") {
    ///     NoteForm()
    ///     Button("Done").sets("composing", to: false)
    /// }
    /// .clientState("composing", false)
    /// ```
    ///
    /// Declare the state with `clientState` on the view or one around it. Escape,
    /// a click outside and `sets(name, to: false)` close the sheet. It needs
    /// Alpine.js, which `NebulaScripts` loads.
    public func sheet<Content: HTML>(
        isPresented name: String,
        @HTMLBuilder content: () -> Content
    ) -> ModalPresentation<Self, Div<Content>> {
        let content = content()
        return ModalPresentation(
            base: self,
            dialog: modalDialog(name, role: nil) { Div { content }.uiStyle(UIStyle().padding(24)) }
        )
    }

    /// Presents an alert, a title, a message and buttons, while the client state
    /// `name` is true.
    ///
    /// ```swift
    /// .alert("Delete this note?", isPresented: "confirming", message: "This cannot be undone.") {
    ///     Button("Delete").onClick(deleteNote, note.id).buttonStyle(.borderedProminent).tint(.red)
    /// }
    /// ```
    ///
    /// The alert has a Cancel button, and any button in it closes it.
    public func alert<Actions: HTML>(
        _ title: String,
        isPresented name: String,
        message: String? = nil,
        @HTMLBuilder actions: () -> Actions
    ) -> ModalPresentation<Self, AlertContent<Actions>> {
        let actions = actions()
        return ModalPresentation(
            base: self,
            dialog: modalDialog(name, role: "alertdialog") {
                AlertContent(name: name, title: title, message: message, actions: actions)
            }
        )
    }

    /// Asks before running a server action: an alert whose `confirm` button runs
    /// `action` with `value`, and closes.
    ///
    /// ```swift
    /// Button("Clear done").presents("confirmClear")
    ///     .confirmationDialog(
    ///         "Clear the done items?", isPresented: "confirmClear",
    ///         confirm: "Clear", role: .destructive, action: clearDone
    ///     )
    /// ```
    public func confirmationDialog<Input>(
        _ title: String,
        isPresented name: String,
        message: String? = nil,
        confirm: String,
        role: ButtonRole? = nil,
        action: Action<Input>,
        value: Input
    ) -> ModalPresentation<Self, AlertContent<Button<Text>>> {
        alert(title, isPresented: name, message: message) {
            confirmButton(confirm, role: role).onClick(action, value)
        }
    }

    /// Asks before running a server action that takes no input.
    public func confirmationDialog(
        _ title: String,
        isPresented name: String,
        message: String? = nil,
        confirm: String,
        role: ButtonRole? = nil,
        action: Action<NoInput>
    ) -> ModalPresentation<Self, AlertContent<Button<Text>>> {
        alert(title, isPresented: name, message: message) {
            confirmButton(confirm, role: role).onClick(action)
        }
    }
}

private func confirmButton(_ title: String, role: ButtonRole?) -> Button<Text> {
    let button = Button(title).type("button").buttonStyle(.borderedProminent)
    return role == .destructive ? button.tint(.red) : button
}

/// The inside of an alert: its title, message and buttons.
public struct AlertContent<Actions: HTML>: HTML {
    var name: String
    var title: String
    var message: String?
    var actions: Actions

    public var body: some HTML {
        VStack(alignment: .leading, spacing: 8) {
            H2(title).font(.headline).uiStyle(UIStyle().setting("margin", "0"))
            if let message {
                P(message).foregroundStyle(.secondaryLabel).uiStyle(UIStyle().setting("margin", "0"))
            }
            HStack(spacing: 8) {
                Spacer()
                Button("Cancel").type("button").sets(name, to: false).buttonStyle(.bordered)
                actions
            }
            // Any button closes the alert, after it does what it does.
            .attribute("x-on:click", "if ($event.target.closest('button')) \(name) = false")
            .padding(.top, 12)
        }
        .padding(24)
    }
}

extension AttributedHTML {
    /// Sets the client state `name` to true when the view is clicked, to present a
    /// sheet or an alert.
    public func presents(_ name: String) -> Self {
        sets(name, to: true)
    }
}
