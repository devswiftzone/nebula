# Changelog

All notable changes to this project are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.7.0] - 2026-12-20

### Added

- Dev reload: open pages refresh when the server restarts, as in a
  watch-build-restart loop. `app.serveDevReload()` (Vapor) or
  `router.serveDevReload()` (Hummingbird) serves an SSE stream that sends the
  process's boot ID; `DevReloadScript()` keeps it open, lets the browser
  reconnect while the server is down, and reloads when a different boot ID
  answers. Connections close on shutdown so it does not wait for them. Meant
  for development only.

## [0.6.1] - 2026-12-17

### Fixed

- Building with the `Vapor5` trait: Vapor 5 has no per-request logger, so the
  authorize-cause warning uses the request-scoped task-local `Logger.current`
  under the trait. The default Vapor 4 path is unchanged.
- The Vapor 5 test helper reads an empty body (a 204) as an empty string instead
  of throwing, and still collects SSE streams; the form-validation test uses
  `unprocessableContent` under the trait. The Vapor 5 CI job builds and passes
  again.
- DocC links resolve again after the 0.5.0/0.6.0 signature changes:
  `Action/init(responding:_:authorize:)` and `LiveHub/send(_:to:_:)`.

## [0.6.0] - 2026-12-17

### Changed

- `ActionError.forbidden` becomes `forbidden(action:cause:)`: `nil` for a
  deliberate policy denial, the thrown error's description when `authorize`
  fails, so an operator can tell a working policy from a backend outage. A
  `switch` or pattern over the old case shape needs the new one. The HTTP
  response is unchanged — 403 with no effects — and the cause never reaches the
  client; it is human-facing diagnostic text, not a machine-readable code.
- Vapor and Hummingbird log a thrown `authorize` cause at warning level before
  answering 403; a deliberate policy denial stays silent.
- The server-actions guide's security examples send per-user data to the
  owner's scope, check ownership in the action on the framework-converted
  input using the same store that performs the mutation, and show the same
  ownership check in both frameworks.

### Added

- Tests pinning the cause's carriage, its absence from the 403 response, and
  the warning-level boundary logging.

## [0.5.0] - 2026-12-17

### Added

- Scopes for live updates: `LiveHub.connect(scope:)` and `send(_:to:)`. A send
  with a scope reaches only that scope's connections; a send without one reaches
  only public connections, never scoped ones. `serveLive(_:at:scope:)` derives
  the scope from the request in Vapor and Hummingbird; a throwing closure
  refuses the connection. The default, all-public behavior is unchanged.
- `authorize:` on `Action`, a closure checked after the `HX-Request` gate and
  before the input converts: `false` or a thrown error answers 403 and nothing
  changes, in both integrations. Actions without one behave as before.
- Security sections in the live-updates and server-actions guides: the
  broadcast default and how scopes close it, scope semantics (nil means public;
  a scoped send to nobody is a silent no-op), session-derived examples for both
  frameworks, and the authorization gate order.
- Tests pinning scope isolation, refusal statuses, and authorization boundaries
  in the core and both integrations.

### Changed

- `ActionError` gained a `forbidden(action:)` case. A `switch` over `ActionError`
  that was exhaustive needs a new branch (or `@unknown default`).
- `LiveHub` delivers scoped sends through a scope index instead of scanning
  every connection; heartbeats still reach every connection.

## [0.4.5] - 2026-12-17

### Added

- `DatePicker` with `datePickerStyle(_:)` (`.date`, `.time` and `.dateTime`) and
  `range(_:)`: picks a date or a time as text, running an action when it changes
  or sitting in a form as a validated input, as Nebula's `TextField`.
- `TextEditor` with `rows(_:)`: several lines of text as a `<textarea>` in a
  form, with the rules, value and errors of its validation.
- A rendering benchmark in `Benchmarks/`, a package of its own with no
  dependencies beyond Nebula: it measures `render(into:)` against `render()`
  and a naive String baseline on a small fragment, a 1000-row page and an
  escape-heavy page, checking the three outputs are equal before measuring.
  `Benchmarks/README.md` has the results and how to run it; CI builds it.
- Tests pinning how validation errors render under the `.grouped` and
  `.columns` form styles.

## [0.4.4] - 2026-12-16

### Added

- `onDelete(_:label:confirm:)` on lists made from data: a delete button on each row
  that runs an action with the row's id, and asks first with `confirm`.
- `swipeActions(_:)`, buttons at a row's trailing edge. On touch screens a swipe
  shows them, with CSS scroll snapping and no JavaScript; with a mouse or the
  keyboard they show on hover or focus.
- `List(_:selection:action:row:)`, rows that are buttons and run an action with
  their id, with the chosen row highlighted, and `List(_:id:row:)`.
- `SearchField` and `searchable(text:prompt:action:target:swap:)`, a search that
  runs an action as the user types.
- `formStyle(_:)` with `FormStyle` (`.grouped` and `.columns`), which lays out a
  form's sections, Nebula's text fields and the controls in rows.

### Changed

- The demos' to-dos have a delete button on each row and a search field, and a
  settings page shows a grouped form that the server checks.

## [0.4.3] - 2026-12-16

### Added

- `List`, a column of rows from a builder or from data, with `ListBuilder`, which
  takes views, `ForEach`, `for` loops and sections.
- `Section` initializers with a header and a footer, as text or HTML, for lists
  and forms.
- `listStyle(_:)` with `ListStyle` (`.insetGrouped`, the default, `.plain`,
  `.inset` and `.sidebar`), as CSS rules that follow dark mode.
- Row settings: `listRowSeparator(_:)`, `listRowBackground(_:)` and
  `listRowInsets(_:)`, with `Visibility`.
- `LabeledContent`, `badge(_:)` and `ContentUnavailableView`.

### Changed

- The demos' to-do list is a `List`, with an empty state, and the guide page shows
  a list in the inset grouped style.

## [0.4.2] - 2026-12-16

### Added

- Modals on `<dialog>`: `sheet(isPresented:content:)`, `alert(_:isPresented:message:actions:)`
  and `confirmationDialog(...)`, which runs a server action when confirmed, with
  `ButtonRole` and `presents(_:)`. The browser traps focus and closes them with
  Escape; a click outside closes them too, and the client state follows.
- Navigation: `NavigationStack` and `NavigationLink`, which fetch the next page
  with htmx, swap the stack, push the URL and take the page's title. Links are
  plain links without JavaScript. `current(_:)` and `StyleCondition.current` mark
  and style the link to the page on screen.

### Changed

- Nebula's runtime script, now `nebula-runtime-2.js`, also takes the CSS rules
  from the `<head>` of pages that htmx swaps part of.
- The demos have a second page, reached with navigation links, with a sheet and an
  alert, and ask before clearing the done to-dos.

## [0.4.1] - 2026-12-16

### Added

- Client state in NebulaUI, on Alpine.js: `clientState(_:_:)`, `toggles(_:on:)`,
  `sets(_:to:on:)` and `visible(when:)`, with `ClientValue` and `ClientCondition`
  (`.equals`, `.not`, `and`, `or`). State names are checked and values quoted.
- `StyleCondition.state(_:)`, a style while client state holds.
- `TabView` and `Tab`, tabs that switch in the browser, following the ARIA tabs
  pattern, with arrow keys.
- `transition(_:animation:)` with `Transition` (`.opacity`, `.scale`, `.slide`,
  `.move(edge:)`, `.offset(y:)`, `combined(with:)`), for `visible(when:)` and for
  content htmx swaps in.
- `animation(_:)` with `Animation` (`.easeInOut`, `.easeIn`, `.easeOut`, `.linear`,
  `.spring`, `delay(_:)`). Transitions and animations respect reduced motion.

### Changed

- The demos' dropdown uses client state and a transition, and a new card shows tabs.

## [0.4.0] - 2026-12-16

### Added

- Conditional styles: `style(when:_:)` with `StyleCondition` for states (`.hover`,
  `.focus`, `.focusVisible`, `.focusWithin`, `.pressed`, `.disabled`, `.enabled`),
  sizes (`.compact`, `.regular`, `.minWidth(_:)`, `.maxWidth(_:)`) and preferences
  (`.dark`, `.light`, `.reducedMotion`), combined with `and(_:)`. Shortcuts
  `focusStyle`, `pressedStyle` and `disabledStyle`, and `hidden(when:)`.
- `HStack.stacksVertically(when:)` for responsive rows.
- Dark mode: `Color(light:dark:)`, the semantic colors `.background`,
  `.secondaryBackground`, `.tertiaryBackground`, `.label`, `.secondaryLabel` and
  `.separator`, and `preferredColorScheme(_:)`.
- Rendering collects CSS rules: `HTMLRenderer.addStyleRule(_:)`,
  `HTMLAttribute.styleRule(_:_:)` and `HTMLAttribute.generatedClassName(for:)`. A
  `Document` writes them in `<head>`; a fragment carries them in a `<style>` before it.
- `NebulaRuntimeScript`, a small script served with the others, which moves the
  rules of htmx and live fragments into `<head>`, once each. `NebulaScripts`
  includes it.
- Button styles, toggles, steppers, sliders and pickers show a focus ring in the
  tint, a pressed state, and no hover while disabled. `ButtonStyle` has `pressed`.

### Changed

- `hoverStyle` is a CSS rule instead of Alpine.js: elements no longer get
  `x-data` and `x-bind:style` for it, and get a generated class instead.
- Rendered fragments that use conditional styles start with a
  `<style data-nebula-styles>` element.
- The segmented picker's selected segment follows the color scheme.
- The demos follow the system's light or dark appearance, and the hero's buttons
  stack on phones.

## [0.3.4] - 2026-12-16

### Added

- NebulaUI grids: `LazyVGrid` and `LazyHGrid` with `GridItem` (`.fixed`,
  `.flexible`, `.adaptive`), and `Grid` with `GridRow` for table-like layouts.
- `ScrollView(_:showsIndicators:)`.
- Text modifiers: `lineLimit(_:)`, `underline(_:color:)`, `strikethrough(_:color:)`,
  `tracking(_:)`, `kerning(_:)`, `lineSpacing(_:)`, `textCase(_:)`,
  `monospacedDigit()`, `monospaced()` and `textSelection(_:)`.
- Layout modifiers: `padding(_:)` with `EdgeInsets`, `fixedSize()`,
  `layoutPriority(_:)` and `hidden()`.
- Accessibility modifiers: `accessibilityLabel(_:)`, `accessibilityHint(_:)`,
  `accessibilityValue(_:)`, `accessibilityHidden(_:)`, `accessibilityAddTraits(_:)`
  and `accessibilityHeading(_:)`.
- `IconLabel`, a title after an icon, with `labelStyle(_:)`.
- The `NebulaIcons` product: Lucide's icons as inline SVG with `Icon` and
  `IconLabel(_:icon:)`, and the `swift package nebula-icons` command, which
  downloads only the icons a target uses into `NebulaIcons.generated.swift`.

### Changed

- The demos use icons on the to-do buttons and an adaptive grid for the features.

## [0.3.3] - 2026-12-16

### Added

- NebulaUI shapes: `Rectangle`, `RoundedRectangle`, `Circle`, `Ellipse` and
  `Capsule`, with `fill(_:)` and `stroke(_:lineWidth:)`.
- Gradients: `LinearGradient`, `RadialGradient` and `AngularGradient`, with
  `Gradient`, `Gradient.Stop`, `UnitPoint` and `Angle`, for `background`, `fill`
  and `foregroundStyle`. Materials, such as `.background(.ultraThinMaterial)`.
- Layers: `overlay(alignment:content:)` and `background(alignment:content:)`.
- `clipShape(_:)`, `clipped()`, `rotationEffect(_:)`, `zIndex(_:)`,
  `aspectRatio(_:contentMode:)` for any view, and the filters `blur(radius:)`,
  `grayscale(_:)`, `saturation(_:)`, `brightness(_:)` and `contrast(_:)`.

### Changed

- `Image.ContentMode` is now the top-level `ContentMode`; the old name still works.
- The demos' NebulaUI card uses gradients, round swatches and an overlay.

## [0.3.2] - 2026-12-16

### Added

- NebulaUI controls: `Toggle`, `Slider`, `Stepper` and `Picker` (`.menu`,
  `.segmented`, `.radioGroup`). With an action they run it with the new value;
  with a `name` they are inputs in a form.
- `ProgressView`, `DisclosureGroup` and `Menu`.
- `buttonStyle(_:)` with `.bordered`, `.borderedProminent`, `.borderless` and
  `.plain`; `tint(_:)` and `Color.accentColor`; `help(_:)`.
- `textFieldStyle(_:)` with `.roundedBorder` and `.plain`, and `inputStyle`,
  `labelStyle`, `fieldStyle` and `errorStyle` for `TextField`.
- `TextField.attribute(_:_:on:)` sets an attribute on one part of the field.
- `FormField.Kind` has `.date`, `.time`, `.dateTimeLocal` and `.color`.

### Changed

- The demos have a live settings card built with the new controls.

## [0.3.1] - 2026-12-16

### Added

- `ActionContext` carries the server's request, so an action can check who is
  asking: `context.request` in `NebulaVapor`, and `context.request` and
  `context.requestContext(as:)` in `NebulaHummingbird`.
- A security section in the server actions documentation.

### Changed

- `serveActions` answers 403 to requests without the `HX-Request` header, so
  another site cannot make a signed-in user's browser run an action. Pass
  `requiresHTMXHeader: false` to serve clients that are not htmx.

## [0.3.0] - 2026-12-15

### Added

- Server actions: `Action` runs named server code from an event in the page,
  with an optional typed input (`Int`, `String`, or any `ActionInput`), and
  answers with nothing or with HTML (`Action(responding:)`).
- `serveActions` in `NebulaVapor` and `NebulaHummingbird` serves them at
  `/_nebula/actions/<name>`.
- The `NebulaUI` module:
  - `VStack`, `HStack`, `ZStack`, `Spacer`, `Divider` and `Image`, with
    alignments and spacing;
  - `Color`, `Font` and `Length`;
  - the modifiers `padding`, `background`, `foregroundStyle`, `frame`,
    `cornerRadius`, `border`, `opacity`, `shadow`, `font`, `bold`, `italic`,
    `multilineTextAlignment`, `offset`, `scaleEffect` and `cursor`, written as
    inline styles, and `UIStyle` for styles of your own;
  - `hoverStyle`, which changes the style on hover in the browser with Alpine.js;
  - `onClick`, `onDoubleClick`, `onHover`, `onMouseEnter`, `onMouseLeave`,
    `onChange`, `onSubmit` and `on(_:_:)`, which run server actions.

### Changed

- The demos run the counter and the to-do buttons as server actions, and have a
  NebulaUI card whose color every open page sees.

## [0.2.0] - 2026-12-15

### Added

- Forms and validation: `FormField`, `FieldRule` (`required`, `minLength`,
  `maxLength`, `email`, `pattern`, `range`, or your own), `FormValidation`,
  `FormValues`, and the `TextField` and `FieldErrors` components. Rules render as
  HTML attributes for the browser and are checked again on the server.
- `TextField.validateOnBlur(at:)` checks a field on the server when it loses focus.
- `req.formValues()` in `NebulaVapor` and `request.formValues()` in `NebulaHummingbird`.
- `HTMXValidationErrorConfig`, which tells htmx to show responses with status 422.

### Changed

- `NebulaScripts` includes `HTMXValidationErrorConfig`. Pass
  `swapsValidationErrors: false` to leave it out.
- The demos have a live to-do list: add, tick, delete and clear to-dos, and every
  open page sees the change. Adding a to-do is validated, and errors show under
  the field.

## [0.1.3] - 2026-12-15

### Fixed

- `NebulaHummingbird` closes live connections when the app shuts down gracefully,
  instead of waiting for them.

### Changed

- The demos show live updates: the counter changes on every open page.
- The Hummingbird demo reads its port from `PORT`.

## [0.1.2] - 2026-12-15

### Added

- Live updates: `Live` regions, `.live()`, `LiveChannel` and `LiveHub` update part
  of a page on every connected client when the server sends HTML, over
  server-sent events.
- `app.serveLive()` in `NebulaVapor` and `router.serveLive()` in `NebulaHummingbird`.
  NebulaVapor closes live connections when the app shuts down.
- `NebulaAssets` embeds htmx's SSE extension 2.2.4, and `NebulaScripts` loads it.

## [0.1.1] - 2026-12-15

### Added

- `HTMLPage` in `NebulaVapor` and `NebulaHummingbird`: a page that conforms to it
  can be returned from a route without wrapping it in `HTMLResponse`.

### Fixed

- `NebulaVapor` stops the build with a clear error when Vapor 5 is resolved but
  the `Vapor5` trait is off, instead of failing on missing Vapor 4 types.

## [0.1.0] - 2026-12-15

### Added

- `Nebula`: a type-safe HTML DSL built on result builders, with no dependencies
  and no Foundation. It renders straight to UTF-8 bytes and escapes all text and
  attribute values.
- htmx support: `hx-*` modifiers, typed swaps and triggers, and `HXRequest` /
  `HXResponse` for the htmx request and response headers.
- Alpine.js support: `x-*` modifiers, event and model modifiers, and transitions.
- `NebulaAssets`: htmx 2.0.11 and Alpine.js 3.17.6, embedded as Swift source.
- `NebulaVapor`: `HTMLResponse`, `request.htmx` and `serveNebulaScripts(at:)` for
  Vapor 4, and for Vapor 5 (beta) with the `Vapor5` trait.
- `NebulaHummingbird`: the same for Hummingbird 2.
- DocC documentation, and the Vapor and Hummingbird demo apps.

[Unreleased]: https://github.com/devswiftzone/nebula/compare/0.4.4...HEAD
[0.4.4]: https://github.com/devswiftzone/nebula/compare/0.4.3...0.4.4
[0.4.3]: https://github.com/devswiftzone/nebula/compare/0.4.2...0.4.3
[0.4.2]: https://github.com/devswiftzone/nebula/compare/0.4.1...0.4.2
[0.4.1]: https://github.com/devswiftzone/nebula/compare/0.4.0...0.4.1
[0.4.0]: https://github.com/devswiftzone/nebula/compare/0.3.4...0.4.0
[0.3.4]: https://github.com/devswiftzone/nebula/compare/0.3.3...0.3.4
[0.3.3]: https://github.com/devswiftzone/nebula/compare/0.3.2...0.3.3
[0.3.2]: https://github.com/devswiftzone/nebula/compare/0.3.1...0.3.2
[0.3.1]: https://github.com/devswiftzone/nebula/compare/0.3.0...0.3.1
[0.3.0]: https://github.com/devswiftzone/nebula/compare/0.2.0...0.3.0
[0.2.0]: https://github.com/devswiftzone/nebula/compare/0.1.3...0.2.0
[0.1.3]: https://github.com/devswiftzone/nebula/compare/0.1.2...0.1.3
[0.1.2]: https://github.com/devswiftzone/nebula/compare/0.1.1...0.1.2
[0.1.1]: https://github.com/devswiftzone/nebula/compare/0.1.0...0.1.1
[0.1.0]: https://github.com/devswiftzone/nebula/releases/tag/0.1.0
