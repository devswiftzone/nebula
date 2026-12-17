# Nebula

[![CI](https://github.com/devswiftzone/nebula/actions/workflows/ci.yml/badge.svg)](https://github.com/devswiftzone/nebula/actions/workflows/ci.yml)
[![Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fdevswiftzone%2Fnebula%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/devswiftzone/nebula)
[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fdevswiftzone%2Fnebula%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/devswiftzone/nebula)

Write server-rendered HTML in Swift, with [htmx](https://htmx.org) and
[Alpine.js](https://alpinejs.dev) built in, and send it from Vapor or Hummingbird.

```swift
struct Counter: HTML {
    var count: Int

    var body: some HTML {
        Div {
            Span("\(count)")
            Button("+1")
                .hxPost("/counter/increment")
                .hxTarget("#counter")
                .hxSwap(.outerHTML)
        }
        .id("counter")
    }
}
```

- **Type-safe HTML.** Elements only get the attributes they support; text and
  attribute values are always escaped.
- **Fast.** Pages render straight to UTF-8 bytes, with no `String` in between.
  The [rendering benchmark](Benchmarks/README.md) measures it.
- **htmx and Alpine.js as Swift.** `hx-*` and `x-*` attributes are modifiers
  with typed values, and htmx request and response headers are typed too.
- **Forms and validation.** Rules declared once are checked by the browser and
  again on the server, which answers with the form and its errors.
- **SwiftUI-like views.** `NebulaUI` has `VStack`, `HStack`, `ZStack`, `Color` and
  modifiers such as `.padding()` and `.background(.blue)`, written as inline styles.
- **Live updates.** `Live` regions change on every open page when the server
  sends new HTML, over server-sent events.
- **Nothing to deploy.** htmx and Alpine.js are embedded in the binary and
  served by one call.
- **No dependencies** in the core `Nebula` module, not even Foundation.

## Installation

Nebula needs Swift 6.2 or later, on macOS 14+ or Linux. Add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/devswiftzone/nebula.git", from: "0.6.1"),
],
targets: [
    .executableTarget(
        name: "App",
        dependencies: [
            .product(name: "NebulaVapor", package: "nebula"),
        ]
    ),
]
```

Pick the product that matches your server:

| Product | Use it for |
| --- | --- |
| `Nebula` | The HTML DSL, htmx and Alpine.js modifiers, htmx header types. No dependencies. |
| `NebulaAssets` | The embedded htmx and Alpine.js scripts, to serve them from another framework. |
| `NebulaVapor` | Nebula, plus `HTMLResponse`, `request.htmx` and script serving for Vapor. |
| `NebulaHummingbird` | The same for Hummingbird 2. |
| `NebulaUI` | SwiftUI-like stacks, grids, colors, modifiers and controls; hover, focus, responsive and dark-mode styles; events that run server actions. |
| `NebulaIcons` | Lucide's icons as inline SVG, with a command that downloads only the icons your code uses. |

`NebulaVapor`, `NebulaHummingbird`, `NebulaUI` and `NebulaIcons` re-export `Nebula`, so one import is enough.

## A page

```swift
import Nebula

struct HomePage: HTML {
    var count: Int

    var body: some HTML {
        Document(title: "Nebula") {
            NebulaScripts()  // htmx and Alpine.js, from /_nebula
        } body: {
            Main {
                H1("Hello from Swift")
                Counter(count: count)
            }
        }
    }
}

let html = HomePage(count: 0).render()  // a String; servers use render(into:)
```

## Vapor

```swift
import NebulaVapor
import Vapor

app.serveNebulaScripts()

app.get { _ in
    HTMLResponse { HomePage(count: 0) }
}

app.post("counter", "increment") { req in
    let count = await counter.increment()
    if req.htmx.isRequest {
        return HTMLResponse { Counter(count: count) }  // just the fragment
    }
    return HTMLResponse { HomePage(count: count) }
}
```

A page that conforms to `HTMLPage` can be returned as it is, with status 200:

```swift
struct AboutPage: HTMLPage {
    var body: some HTML {
        Document(title: "About") { NebulaScripts() } body: { H1("About") }
    }
}

app.get("about") { _ in AboutPage() }
```

`NebulaVapor` builds against Vapor 4. For Vapor 5 (beta), turn on the `Vapor5`
trait; the API is the same, and the build stops with a clear error if you forget it:

```swift
.package(url: "https://github.com/devswiftzone/nebula.git", from: "0.6.1", traits: ["Vapor5"]),
```

## Hummingbird

```swift
import Hummingbird
import NebulaHummingbird

let router = Router()
router.serveNebulaScripts()

router.get("/") { _, _ in
    HTMLResponse(HomePage(count: 0))
}
```

## Forms and validation

Declare each field once: the browser checks its rules before sending, and the
server checks them again and shows the errors.

```swift
enum SignupForm {
    static let email = FormField("email", label: "Email", kind: .email, rules: [.required, .email()])
    static let fields = [email]
}

// In the page
TextField(SignupForm.email, validation)

// On the server
app.post("signup") { req in
    let validation = FormValidation(try await req.formValues(), fields: SignupForm.fields)
    guard validation.isValid else {
        return HTMLResponse(status: .unprocessableEntity) { SignupFormView(validation: validation) }
    }
    // …
}
```

`NebulaScripts` tells htmx to show 422 responses, so the form comes back with its
errors in place.

## Live updates

Update part of a page on every connected client, with no JavaScript:

```swift
extension LiveChannel {
    static let counter: LiveChannel = "counter"
}

// In the page
Main {
    Live(.counter) {          // replaced on every open page
        Counter(count: count)
    }
}
.live()                       // one live connection for the page

// On the server
app.serveLive()

app.post("counter", "increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }
    return HTMLResponse { Counter(count: count) }
}
```

## NebulaUI

Lay out and style pages with SwiftUI-like views, and run server code from events:

```swift
import NebulaUI

let increment = Action("counter.increment") { _ in
    let count = await counter.increment()
    await LiveHub.shared.send(.counter) { Counter(count: count) }   // every open page
}

struct Counter: HTML {
    var count: Int

    var body: some HTML {
        HStack(spacing: 12) {
            Span("\(count)").font(.largeTitle.bold())
            Spacer()
            Button("+1")
                .padding(.horizontal, 16)
                .background(.indigo)
                .foregroundStyle(.white)
                .cornerRadius(8)
                .hoverStyle { $0.background(.blue).scaleEffect(1.05) }   // CSS, in the browser
                .onClick(increment)                                      // on the server
        }
        .padding()
    }
}

// On the server
app.serveLive()
app.serveActions(increment)
```

Put `UIStyles()` once in the page's `<head>`, next to `NebulaScripts()`.

Controls run an action with their new value, and the server sends the new state to
every open page:

```swift
Toggle("Notifications", isOn: settings.notifications, action: setNotifications)
Slider("Volume", value: settings.volume, in: 0...100, action: setVolume)
Stepper("Text size", value: settings.fontSize, in: 12...24, action: setFontSize)
Picker("Theme", selection: settings.theme, options: themes, action: setTheme).pickerStyle(.segmented)
```

There are also `ProgressView`, `DisclosureGroup`, `Menu`, `buttonStyle(_:)`,
`textFieldStyle(_:)` and `tint(_:)`.

Shapes, gradients and layers:

```swift
Image("/avatar.png", alt: "Ada")
    .frame(width: 64, height: 64)
    .clipShape(Circle())
    .overlay(alignment: .bottomTrailing) {
        Circle().fill(.green).frame(width: 14, height: 14)
    }

H1("Nebula").foregroundStyle(LinearGradient(colors: [.purple, .orange], startPoint: .leading, endPoint: .trailing))
```

Grids, scroll views, and text and accessibility modifiers:

```swift
LazyVGrid(columns: [GridItem(.adaptive(minimum: 160))], spacing: 16) {
    ForEach(products) { ProductCard(product: $0) }
}

ScrollView { messages }.frame(maxHeight: 300)

P(summary).lineLimit(3)
Div { chart }.accessibilityLabel("Sales by month")
```

Styles for states, screen sizes and dark mode, as CSS rules Nebula collects into
the page:

```swift
HStack { sidebar; content }
    .stacksVertically(when: .compact)                    // a column on phones

Button("Save")
    .buttonStyle(.borderedProminent)                     // with focus, pressed and disabled states
    .style(when: .focusVisible) { $0.scaleEffect(1.05) }

Document(title: "Notes") { NebulaScripts(); UIStyles() } body: { app }
    .background(.background)                             // Color(light:dark:) and semantic colors
    .preferredColorScheme(nil)                           // follow the system
```

State that lives in the browser, tabs and transitions, with no JavaScript to write:

```swift
VStack {
    Button("Details").toggles("open")
    P("More about it.").visible(when: "open").transition(.opacity)
}
.clientState("open", false)

TabView {
    Tab("Profile") { ProfileForm() }
    Tab("Billing") { BillingForm() }
}
```

Modals on `<dialog>`, a confirmation before a server action, and links that swap
the page without a reload:

```swift
Button("Clear done").presents("confirmClear")
    .confirmationDialog("Clear the done items?", isPresented: "confirmClear",
                        confirm: "Clear", role: .destructive, action: clearDone)

NavigationStack {
    NavigationLink("Settings", destination: "/settings")
    content
}
```

Lists with sections, labeled values, badges and an empty state:

```swift
List {
    Section("Account") {
        LabeledContent("Plan", value: "Pro")
    }
    Section("Inbox", footer: "Older messages are archived.") {
        ForEach(folders) { Text($0.name).badge($0.unread) }
    }
}
.listStyle(.insetGrouped)                                // or .plain, .inset, .sidebar
```

Rows to delete, swipe or choose, a search field, and forms in grouped sections:

```swift
List(todos) { TodoRow(todo: $0) }
    .onDelete(deleteTodo, confirm: "Delete this to-do?")  // a swipe on phones
    .searchable(prompt: "Search", action: search, target: "#todos")

Form {
    Section("Profile") { TextField(ProfileFields.name, validation) }
    Section("") { Button("Save").type("submit") }
}
.formStyle(.grouped)
```

### Icons

`NebulaIcons` draws [Lucide](https://lucide.dev)'s icons as inline SVG:

```swift
import NebulaIcons

Button { IconLabel("Settings", icon: .settings) }
Button { Icon(.trash2, label: "Delete") }
```

It holds no icons itself. This command finds the icons your code uses, downloads
only those, and writes them to `NebulaIcons.generated.swift` in your target:

```sh
swift package --allow-network-connections all:443 \
  --allow-writing-to-package-directory nebula-icons
```

Commit the file: builds need no network and the binary holds only your icons.
Run the command again when you use another icon.

## Alpine.js

```swift
Div {
    Button("Options")
        .xOn("click", "open = !open")
    Ul {
        Li("Profile")
        Li("Sign out")
    }
    .xShow("open")
    .xTransition()
    .xOn("click", "open = false", modifiers: .outside)
}
.xData("{ open: false }")
```

## Documentation and examples

- [Documentation](https://swiftpackageindex.com/devswiftzone/nebula/documentation/nebula):
  getting started, components, htmx, Alpine.js, Vapor and Hummingbird.
- [NebulaUI documentation](https://swiftpackageindex.com/devswiftzone/nebula/documentation/nebulaui):
  layout, grids, styling, conditional styles and dark mode, client state and
  animation, modals and navigation, interactions, controls,
  and shapes and gradients; and
  [NebulaIcons](https://swiftpackageindex.com/devswiftzone/nebula/documentation/nebulaicons).
- [`Examples/VaporDemo`](Examples/VaporDemo) and
  [`Examples/HummingbirdDemo`](Examples/HummingbirdDemo): the same live counter,
  live to-do list, NebulaUI card, live settings, tabs, icons, client-state dropdown,
  a confirmation dialog, and a second page reached without a reload, on each server.

## Updating htmx and Alpine.js

The embedded scripts are generated Swift source. To move to other versions:

```sh
scripts/update-assets.sh                       # the latest releases
scripts/update-assets.sh 2.0.11 3.17.6 2.2.4   # htmx, Alpine.js, htmx SSE extension
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Report security issues as described in
[SECURITY.md](SECURITY.md).

## License

Nebula is released under the [MIT License](LICENSE). htmx and Alpine.js are
embedded under their own licenses; see [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
Nebula ships no icons: the Lucide icons `nebula-icons` downloads carry Lucide's
license in the file it writes.
