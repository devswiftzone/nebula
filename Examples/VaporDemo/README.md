# VaporDemo

A small Vapor 4 app built with `NebulaVapor`: a live htmx counter and a live
to-do list, which update without a page reload on every open page, and an
Alpine.js dropdown. The pages come from [`DemoPages`](../DemoPages), which the
Hummingbird demo shares.

## Run it

From this folder:

```sh
swift run
```

or from the repository root:

```sh
swift run --package-path Examples/VaporDemo
```

Then open <http://localhost:8080> in two tabs. Click **+1**, or add, tick and delete to-dos, in one: the other updates too.

## What to look at

- `app.serveLive()` serves the live connection, and `POST /counter/increment`
  sends the new counter to every open page with `LiveHub.shared.send(.counter)`.
- The `/todos` routes change the list kept in `TodoStore` and answer with the new
  `TodoList`, which `listChanged` also sends to every open page on the `.todos` channel.
  The list lives in memory, so it starts empty each time the app starts.
- `POST /todos` checks the title with `FormValidation` and `TodoFields`: try a
  title of only spaces, which the browser lets through, to see the server's error.
- `Examples/DemoPages/Sources/DemoPages/Todos.swift`: the to-do components.
- `Sources/VaporDemo/main.swift`: the routes. `app.serveNebulaScripts()` serves
  htmx and Alpine.js under `/_nebula`, and each route returns an `HTMLResponse`.
- `POST /counter/increment` returns only the `Counter` fragment, which htmx swaps in:

  ```sh
  curl -X POST -H 'HX-Request: true' http://localhost:8080/counter/increment
  ```
