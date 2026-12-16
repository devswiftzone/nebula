import NebulaUI

/// The fields of the profile form. The rules are checked in the browser and again
/// on the server.
public enum ProfileFields {
    public static let name = FormField(
        "name", label: "Name", placeholder: "Ada Lovelace",
        rules: [.required(message: "Write your name."), .maxLength(80)]
    )
    public static let email = FormField(
        "email", label: "Email", kind: .email, placeholder: "ada@example.com",
        rules: [.required(message: "Write your email."), .email()]
    )

    public static let all = [name, email]

    static let languages = [
        PickerOption("English", value: "en"),
        PickerOption("Español", value: "es"),
        PickerOption("Français", value: "fr"),
    ]
}

/// The profile the settings page edits.
public struct Profile: Sendable, Equatable {
    public var name = "Ada Lovelace"
    public var email = "ada@example.com"
    public var newsletter = true
    public var language = "en"
    public var itemsPerPage = 20

    public init() {}

    /// The profile with the values of a sent form. The text fields are checked
    /// with ``ProfileFields``; the controls' values are clamped to what they offer.
    init(_ validation: FormValidation) {
        let values = validation.values
        name = validation.value(for: ProfileFields.name) ?? ""
        email = validation.value(for: ProfileFields.email) ?? ""
        newsletter = values["newsletter"] == "true"
        let language = values["language"] ?? ""
        self.language = ProfileFields.languages.contains { $0.value == language } ? language : "en"
        itemsPerPage = min(max(values.value("itemsPerPage", as: Int.self) ?? 20, 5), 50)
    }

    /// The text fields' values, for the form's ``TextField``s.
    var validation: FormValidation {
        FormValidation(["name": name, "email": email], fields: [])
    }
}

/// The saved profile, kept in memory and shared by every request.
public actor ProfileStore {
    public private(set) var current = Profile()

    public init() {}

    func save(_ profile: Profile) {
        current = profile
    }
}

/// The settings page: a form in the grouped style.
public struct SettingsPage: HTML {
    public var profile: Profile

    public init(profile: Profile) {
        self.profile = profile
    }

    /// The page with the saved profile.
    public static func current() async -> SettingsPage {
        SettingsPage(profile: await DemoState.profile.current)
    }

    public var body: some HTML {
        DemoLayout(title: "Settings · Nebula", page: .settings) {
            H1("Settings").class("text-4xl font-bold tracking-tight")
            P("A Form in the grouped style. The server checks it, and answers with its errors or a saved message.")
                .foregroundStyle(.mutedText)
                .padding(.top, 8)
            Div { ProfileForm(profile: profile, validation: profile.validation) }
                .uiStyle(UIStyle().setting("margin-top", "24px").frame(maxWidth: 560))
        }
    }
}

/// The profile form. Sending it runs ``DemoActions/saveProfile``, which answers
/// with the form: with its errors (status 422), or with a saved message.
public struct ProfileForm: HTML {
    var profile: Profile
    var validation: FormValidation
    var isSaved = false

    public var body: some HTML {
        Form {
            Section("Profile") {
                TextField(ProfileFields.name, validation)
                TextField(ProfileFields.email, validation)
            }
            Section("Preferences", footer: "Nebula sends at most one email a month.") {
                Toggle("Newsletter", isOn: profile.newsletter, name: "newsletter")
                Picker("Language", selection: profile.language, options: ProfileFields.languages, name: "language")
                    .pickerStyle(.menu)
                Stepper("Items per page", value: profile.itemsPerPage, in: 5...50, step: 5, name: "itemsPerPage")
            }
            Section("About") {
                LabeledContent("Framework", value: "Nebula")
                LabeledContent("Page", value: "/settings")
            }
            Section("") {
                Button("Save").type("submit")
            }
            if isSaved {
                P("Saved.")
                    .role("status")
                    .foregroundStyle(.green)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }
        }
        .formStyle(.grouped)
        .onSubmit(DemoActions.saveProfile, target: .this)
        .tint(.brand)
    }
}
