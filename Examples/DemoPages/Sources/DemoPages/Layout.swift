import NebulaUI

/// The demo's pages, for the navigation bar.
enum DemoPage {
    case home
    case guide
    case settings
}

/// What every page of the demo shares: the `<head>`, the live connection, and a
/// navigation stack whose links swap the page without reloading it.
struct DemoLayout<Content: HTML>: HTML {
    var title: String
    var page: DemoPage
    var content: Content

    init(title: String, page: DemoPage, @HTMLBuilder content: () -> Content) {
        self.title = title
        self.page = page
        self.content = content()
    }

    var body: some HTML {
        Document(title: title) {
            // Tailwind's browser build, so the demo needs no CSS build step.
            Script().src("https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4")
            NebulaScripts()
            UIStyles()  // the few rules NebulaUI's layout needs
        } body: {
            Main {
                // The links replace the stack, and keep the live connection outside it.
                NavigationStack {
                    NavigationBar(page: page)
                    content
                }
            }
            .class("mx-auto max-w-5xl px-6 py-10")
            .live()  // one live connection for the page
        }
        .background(.pageBackground)
        .foregroundStyle(.pageText)
        .preferredColorScheme(nil)  // light or dark, as the system is
        .class("antialiased")
    }
}

/// Links to the demo's pages. It is inside the stack, so the current link changes with it.
struct NavigationBar: HTML {
    var page: DemoPage

    var body: some HTML {
        Nav {
            HStack(spacing: 20) {
                link("Home", to: "/", isCurrent: page == .home)
                link("Guide", to: "/guide", isCurrent: page == .guide)
                link("Settings", to: "/settings", isCurrent: page == .settings)
            }
        }
        .aria("label", "Pages")
        .padding(.bottom, 24)
    }

    private func link(_ title: String, to destination: String, isCurrent: Bool) -> some HTML {
        NavigationLink(title, destination: destination)
            .current(isCurrent)
            .foregroundStyle(.mutedText)
            .uiStyle(UIStyle().setting("text-decoration", "none").fontWeight(.medium))
            .hoverStyle { $0.foregroundStyle(.pageText) }
            .style(when: .current) { $0.foregroundStyle(.brand).underline() }
    }
}

/// A second page, to show navigation without reloads, a sheet and an alert.
public struct GuidePage: HTML {
    public init() {}

    public var body: some HTML {
        DemoLayout(title: "Guide · Nebula", page: .guide) {
            H1("Guide").class("text-4xl font-bold tracking-tight")
            P(
                "This page came without a reload: the link fetched it with htmx, swapped the navigation stack and pushed the URL. Back works too."
            )
            .foregroundStyle(.mutedText)
            .padding(.top, 8)
            VStack(alignment: .leading, spacing: 12) {
                H2("Modals").font(.headline)
                P("A sheet and an alert on <dialog>: focus stays inside, and Escape or a click outside closes them.")
                    .foregroundStyle(.mutedText)
                HStack(spacing: 12) {
                    Button("Open a sheet").type("button").presents("sheet").buttonStyle(.borderedProminent)
                    Button("Show an alert").type("button").presents("alert").buttonStyle(.bordered)
                }
                .sheet(isPresented: "sheet") {
                    VStack(alignment: .leading, spacing: 12) {
                        H2("A sheet").font(.title2)
                        P("Any content goes here: a form, a detail, a picker.")
                        Button("Done").type("button").sets("sheet", to: false).buttonStyle(.borderedProminent)
                    }
                }
                .alert(
                    "Nothing to delete", isPresented: "alert",
                    message: "Alerts have a Cancel button, and any button closes them."
                ) {
                    Button("OK").type("button").buttonStyle(.borderedProminent)
                }
            }
            .clientState("sheet", false)
            .clientState("alert", false)
            .card()
            .tint(.brand)
            .padding(.top, 32)
            VStack(alignment: .leading, spacing: 12) {
                H2("Lists").font(.headline)
                P(
                    "A List in the inset grouped style: each section is a card, with its header above and its footer below."
                )
                .foregroundStyle(.mutedText)
                List {
                    Section("About") {
                        LabeledContent("Framework", value: "Nebula")
                        LabeledContent("Runtime", value: "htmx + Alpine.js")
                    }
                    Section("Inbox", footer: "Badges show counts; zero shows nothing.") {
                        Text("Unread").badge(3)
                        Text("Flagged").badge("New")
                        Text("Archived").badge(0)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .card()
            .uiStyle(UIStyle().setting("margin-top", "24px"))
        }
    }
}
