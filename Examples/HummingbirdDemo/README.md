# HummingbirdDemo

A small Hummingbird 2 app built with `NebulaHummingbird`: a live counter, a live
to-do list and a NebulaUI card, which update without a page reload on every open
page, and an Alpine.js dropdown. The pages come from [`DemoPages`](../DemoPages),
which the Vapor demo shares.

## Run it

From this folder:

```sh
swift run
```

or from the repository root:

```sh
swift run --package-path Examples/HummingbirdDemo
```

Then open <http://127.0.0.1:8080> in two tabs. Click **+1**, pick a color, move a setting, or add, tick and delete to-dos, in one: the other updates too.
Set `PORT` to use another port: `PORT=8081 swift run`.

## What to look at

- `router.serveActions(DemoActions.all)` serves the server actions in
  `Examples/DemoPages/Sources/DemoPages/DemoActions.swift`: the counter, the
  to-dos' tick, delete and clear buttons, and the color picker. Each changes the
  state and sends the new HTML to every open page with `LiveHub.shared.send`, and
  `router.serveLive()` serves that live connection.
- `Examples/DemoPages/Sources/DemoPages/NebulaUICard.swift`: a card written only
  with NebulaUI: stacks, a `ZStack` over a gradient, an `overlay`, round swatches
  cut with `clipShape(Circle())`, `hoverStyle`, and
  buttons with `.onClick(DemoActions.pickSwatch, swatch.name)`.
- `Examples/DemoPages/Sources/DemoPages/SettingsCard.swift`: NebulaUI's `Toggle`,
  `Slider`, `Stepper`, segmented `Picker` and `ProgressView`, each running an action
  in `DemoActions` that sends the new settings to every open page.
- `POST /todos` is a route of its own: it checks the title with `FormValidation`
  and `TodoFields`, and answers with the form and its errors. Try a title of only
  spaces, which the browser lets through, to see the server's error. The list
  lives in memory, so it starts empty each time the app starts.
- `Sources/HummingbirdDemo/main.swift`: the routes. `router.serveNebulaScripts()` serves htmx and
  Alpine.js under `/_nebula`.
- Run an action with curl, and watch the other tabs update. Actions need the
  `HX-Request` header, which htmx sends, so other sites cannot run them:

  ```sh
  curl -X POST -H 'HX-Request: true' http://127.0.0.1:8080/_nebula/actions/counter.increment
  curl -X POST -H 'HX-Request: true' -d value=Teal http://127.0.0.1:8080/_nebula/actions/swatch.pick
  ```
