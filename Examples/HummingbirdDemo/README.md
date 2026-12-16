# HummingbirdDemo

A small Hummingbird 2 app built with `NebulaHummingbird`: an htmx counter that
updates without a page reload, and an Alpine.js dropdown. The pages come from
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

Then open <http://127.0.0.1:8080>.

## What to look at

- `Sources/HummingbirdDemo/main.swift`: the routes. `router.serveNebulaScripts()`
  serves htmx and Alpine.js under `/_nebula`, and each route returns an `HTMLResponse`.
- `POST /counter/increment` returns only the `Counter` fragment, which htmx swaps in:

  ```sh
  curl -X POST -H 'HX-Request: true' http://127.0.0.1:8080/counter/increment
  ```
