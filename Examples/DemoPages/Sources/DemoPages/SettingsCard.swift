import NebulaUI

extension LiveChannel {
    /// The shared settings, which every open copy of the home page shows.
    public static let settings: LiveChannel = "settings"
}

/// Settings that every visitor shares, to show NebulaUI's controls.
public struct Settings: Sendable, Equatable {
    public var notifications = true
    public var volume = 40.0
    public var fontSize = 16
    public var theme = "light"
    public var reminder = ""

    public init() {}

    public static let themes = [
        PickerOption("Light", value: "light"),
        PickerOption("Sepia", value: "sepia"),
        PickerOption("Dark", value: "dark"),
    ]
}

/// The shared settings.
public actor SettingsStore {
    public private(set) var current = Settings()

    public init() {}

    public func update(_ change: (inout Settings) -> Void) -> Settings {
        change(&current)
        return current
    }
}

/// A card of controls. Each control runs a server action, and the server sends the
/// card back to every open page, so moving a control moves it everywhere.
public struct SettingsCard: HTML {
    public var settings: Settings

    public init(settings: Settings) {
        self.settings = settings
    }

    public var body: some HTML {
        VStack(alignment: .leading, spacing: 16) {
            Toggle("Notifications", isOn: settings.notifications, action: DemoActions.setNotifications)
            Slider(
                "Volume: \(Int(settings.volume))", value: settings.volume, in: 0...100, step: 5,
                action: DemoActions.setVolume
            )
            .frame(maxWidth: .infinity)
            Stepper("Text size", value: settings.fontSize, in: 12...24, step: 2, action: DemoActions.setFontSize)
            Picker("Theme", selection: settings.theme, options: Settings.themes, action: DemoActions.setTheme)
                .pickerStyle(.segmented)
            DatePicker("Reminder", selection: settings.reminder, action: DemoActions.setReminder)
                .datePickerStyle(.dateTime)
                .textFieldStyle(.roundedBorder)
            P(settings.notifications ? "The quick brown fox jumps over the lazy dog." : "Notifications are off.")
                .font(.system(size: Double(settings.fontSize)))
                .padding(12)
                .cornerRadius(8)
                .background(preview.background)
                .foregroundStyle(preview.text)
                .frame(maxWidth: .infinity)
            ProgressView("Volume", value: settings.volume, total: 100)
        }
    }

    private var preview: (background: Color, text: Color) {
        switch settings.theme {
        case "dark": (Color("#1e293b"), Color("#f1f5f9"))
        case "sepia": (Color("#f4ecd8"), Color("#5b4636"))
        default: (Color("#f8fafc"), Color("#0f172a"))
        }
    }
}

/// The card around the live settings.
struct SettingsPanel: HTML {
    var settings: Settings

    var body: some HTML {
        VStack(alignment: .leading, spacing: 12) {
            H3("Live settings").font(.headline)
            P("NebulaUI controls: each one runs a server action. Open two tabs and move one.")
                .font(.subheadline)
                .foregroundStyle(.mutedText)
            Live(.settings) {
                SettingsCard(settings: settings)
            }
            .frame(maxWidth: .infinity)
            NoteForm()
        }
        .card()
        .tint(.brand)
    }
}

/// A small form with a ``TextEditor``. Sending it runs ``DemoActions/saveNote``,
/// which answers with the form: with its errors (status 422), or with a saved message.
struct NoteForm: HTML {
    /// The rules of the note, checked in the browser and again on the server.
    static let rules: [FieldRule] = [.required(message: "Write a note."), .maxLength(140)]

    var validation: FormValidation = .empty
    var isSaved = false

    var body: some HTML {
        Form {
            VStack(alignment: .leading, spacing: 12) {
                TextEditor("Note", name: "note", rules: Self.rules, validation: validation)
                    .rows(3)
                    .textFieldStyle(.roundedBorder)
                if isSaved {
                    P("Saved.").role("status").foregroundStyle(.green)
                }
                Button("Save note").type("submit").buttonStyle(.borderedProminent)
            }
        }
        .onSubmit(DemoActions.saveNote, target: .this)
    }
}
