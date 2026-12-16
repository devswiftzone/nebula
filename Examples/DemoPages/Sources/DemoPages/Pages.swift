import NebulaIcons
import NebulaUI

extension LiveChannel {
    /// The counter's updates, which every open copy of the home page shows.
    public static let counter: LiveChannel = "counter"
}

/// The demo's home page: a landing section, a live counter, an Alpine dropdown, a
/// NebulaUI card and a live to-do list.
public struct HomePage: HTML {
    public var count: Int
    public var todos: [Todo]
    public var swatch: String
    public var settings: Settings

    public init(count: Int, todos: [Todo] = [], swatch: String = Swatch.all[0].name, settings: Settings = Settings()) {
        self.count = count
        self.todos = todos
        self.swatch = swatch
        self.settings = settings
    }

    /// The page with the current state of the demo.
    public static func current() async -> HomePage {
        HomePage(
            count: await DemoState.counter.count,
            todos: await DemoState.todos.all,
            swatch: await DemoState.swatch.name,
            settings: await DemoState.settings.current
        )
    }

    public var body: some HTML {
        Document(title: "Nebula") {
            // Tailwind's browser build, so the demo needs no CSS build step.
            Script().src("https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4")
            NebulaScripts()
            UIStyles()  // the few rules NebulaUI's layout needs
        } body: {
            Main {
                Hero()
                Features()
                Section {
                    H2("Try it").class("text-2xl font-semibold")
                    Div {
                        // Replaced on every open page when the server sends a new counter.
                        Live(.counter) {
                            Counter(count: count)
                        }
                        Dropdown()
                        NebulaUICard(swatch: swatch)
                        SettingsPanel(settings: settings)
                        TabsCard()
                        TodoCard(todos: todos)
                    }
                    .class("mt-6 grid gap-6 md:grid-cols-2")
                }
                .class("mt-16")
            }
            .class("mx-auto max-w-5xl px-6 py-16")
            .live()  // one live connection for the page
        }
        .background(.pageBackground)
        .foregroundStyle(.pageText)
        .preferredColorScheme(nil)  // light or dark, as the system is
        .class("antialiased")
    }
}

struct Hero: HTML {
    var body: some HTML {
        Header {
            P("Nebula").class("text-sm font-semibold uppercase tracking-widest text-indigo-600 dark:text-indigo-400")
            H1("Build web pages in Swift").class("mt-3 text-5xl font-bold tracking-tight")
            P("A result-builder DSL for HTML, with htmx and Alpine.js built in, for Vapor and Hummingbird.")
                .class("mt-4 max-w-2xl text-lg text-slate-600 dark:text-slate-400")
            HStack(spacing: 12) {
                A("htmx")
                    .href("https://htmx.org")
                    .buttonStyle(.borderedProminent)
                A("Alpine.js")
                    .href("https://alpinejs.dev")
                    .buttonStyle(.bordered)
            }
            .stacksVertically(when: .compact)  // full-width buttons on phones
            .tint(.brand)
            .class("mt-8")
        }
    }
}

struct Feature {
    var icon: Icon.Name
    var badge: String
    var title: String
    var summary: String
}

struct Features: HTML {
    let features = [
        Feature(
            icon: .code, badge: "Render", title: "Typed HTML",
            summary: "Elements, attributes and components checked by the compiler, escaped by default."
        ),
        Feature(
            icon: .server, badge: "htmx", title: "Server-driven UI",
            summary: "hx-get, hx-swap and friends as Swift modifiers, plus helpers for the htmx headers."
        ),
        Feature(
            icon: .mousePointerClick, badge: "Alpine", title: "Client state",
            summary: "x-data, x-show and x-on for the small interactions that need no round trip."
        ),
        Feature(
            icon: .radio, badge: "Live", title: "Live updates",
            summary: "Server actions and server-sent events keep every open page in step."
        ),
        Feature(
            icon: .layoutGrid, badge: "NebulaUI", title: "SwiftUI-style views",
            summary: "Stacks, grids, controls, shapes and modifiers that write the CSS for you."
        ),
        Feature(
            icon: .shieldCheck, badge: "Forms", title: "Validated forms",
            summary: "Fields and rules declared once, checked on the server, errors shown in place."
        ),
    ]

    var body: some HTML {
        Section {
            H2("Why Nebula").class("text-2xl font-semibold")
            // As many columns as fit, each at least 240 points wide: no breakpoints.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 24)], alignment: .leading, spacing: 24) {
                for feature in features {
                    Article {
                        HStack(spacing: 8) {
                            Icon(feature.icon).size(20).foregroundStyle(.brand)
                            Span(feature.badge)
                                .class(
                                    "rounded-full bg-indigo-50 px-2 py-1 text-xs font-medium text-indigo-700 "
                                        + "dark:bg-indigo-950 dark:text-indigo-300")
                        }
                        H3(feature.title).class("mt-3 text-lg font-semibold")
                        P(feature.summary).class("mt-2 text-slate-600 dark:text-slate-400").lineLimit(3)
                    }
                    .card()
                    .class("h-full")
                }
            }
            .class("mt-6")
            .frame(maxWidth: .infinity)
        }
        .class("mt-16")
    }
}

/// A counter kept on the server. The button runs a server action, which sends the
/// new counter to every open page.
public struct Counter: HTML {
    public var count: Int

    public init(count: Int) {
        self.count = count
    }

    public var body: some HTML {
        Div {
            H3("Live counter").class("font-semibold")
            P("Each click runs a server action. Open this page in two tabs: both update.")
                .class("text-sm text-slate-600 dark:text-slate-400")
            Div {
                Span("\(count)").class("text-4xl font-bold tabular-nums")
                Button("+1")
                    .type("button")
                    .onClick(DemoActions.increment)
                    .class("rounded-md bg-indigo-600 px-4 py-2 text-white hover:bg-indigo-500")
            }
            .class("mt-4 flex items-center gap-4")
        }
        .card()
    }
}

/// A dropdown that opens and closes in the browser, with no request.
struct Dropdown: HTML {
    var body: some HTML {
        Div {
            H3("Client-state dropdown").class("font-semibold")
            P("Opens without a request, with a transition; click outside to close it.")
                .class("text-sm text-slate-600 dark:text-slate-400")
            Div {
                Button("Options")
                    .type("button")
                    .toggles("open")
                    .style(when: .state("open")) { $0.background(.cardBorder) }
                    .class(
                        "rounded-md border border-slate-300 px-4 py-2 dark:border-slate-600 hover:bg-slate-50 dark:hover:bg-slate-700"
                    )
                Ul {
                    for item in ["Profile", "Settings", "Sign out"] {
                        Li(item).class("px-4 py-2 hover:bg-slate-50 dark:hover:bg-slate-700")
                    }
                }
                .visible(when: "open")
                .transition(.scale(0.95).combined(with: .offset(y: -4)))
                .xOn("click", "open = false", modifiers: .outside)
                .class(
                    "absolute mt-2 w-48 rounded-md border border-slate-200 bg-white py-1 shadow-lg "
                        + "dark:border-slate-700 dark:bg-slate-800")
            }
            .clientState("open", false)
            .class("relative mt-4")
        }
        .card()
    }
}

/// Tabs that switch in the browser, and a detail that opens with a transition:
/// client state, with no request.
struct TabsCard: HTML {
    var body: some HTML {
        VStack(alignment: .leading, spacing: 8) {
            H3("Tabs and client state").font(.headline)
            P("TabView switches in the browser, with no request. The arrow keys move between tabs.")
                .font(.subheadline)
                .foregroundStyle(.mutedText)
            TabView(id: "demo-tabs") {
                Tab("Overview") {
                    P("Every tab is in the page; Alpine.js shows the chosen one.")
                }
                Tab("Details") {
                    VStack(alignment: .leading, spacing: 8) {
                        Button("Show more").toggles("more").buttonStyle(.bordered)
                        P("Shown with visible(when:) and a transition, all in Swift.")
                            .visible(when: "more")
                            .transition(.opacity.combined(with: .offset(y: -8)))
                    }
                    .clientState("more", false)
                }
                Tab("Shortcuts") {
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 4) {
                        GridRow {
                            Span("← →").monospaced(); Span("Previous and next tab")
                        }
                        GridRow {
                            Span("Tab").monospaced(); Span("Into the panel")
                        }
                    }
                }
            }
            .tint(.brand)
            .frame(maxWidth: .infinity)
        }
        .card()
        .class("md:col-span-2")
    }
}
