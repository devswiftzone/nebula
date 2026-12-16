# HummingbirdDemo

A small Hummingbird 2 app built with `NebulaHummingbird`: a live htmx counter that
updates without a page reload, on every open page, and an Alpine.js dropdown. The pages come from
[`DemoPages`](../DemoPages), which the Vapor demo shares.

## Run it

From this folder:

```sh
swift run
```

or from the repository root:

```sh
swift run --package-path Examples/HummingbirdDemo
```

Then open <http://127.0.0.1:8080> in two tabs and click **+1** in one: the other updates too.
Set `PORT` to use another port: `PORT=8081 swift run`.

## What to look at

- `router.serveLive()` serves the live connection, and `POST /counter/increment`
  sends the new counter to every open page with `LiveHub.shared.send(.counter)`.
- `Sources/HummingbirdDemo/main.swift`: the routes. `router.serveNebulaScripts()`
  serves htmx and Alpine.js under `/_nebula`, and each route returns an `HTMLResponse`.
- `POST /counter/increment` returns only the `Counter` fragment, which htmx swaps in:

  ```sh
  curl -X POST -H 'HX-Request: true' http://127.0.0.1:8080/counter/increment
  ```
