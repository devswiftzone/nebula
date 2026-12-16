# VaporDemo

A small Vapor 4 app built with `NebulaVapor`: an htmx counter that updates
without a page reload, and an Alpine.js dropdown. The pages come from
[`DemoPages`](../DemoPages), which the Hummingbird demo shares.

## Run it

From this folder:

```sh
swift run
```

or from the repository root:

```sh
swift run --package-path Examples/VaporDemo
```

Then open <http://localhost:8080>.

## What to look at

- `Sources/VaporDemo/main.swift`: the routes. `app.serveNebulaScripts()` serves
  htmx and Alpine.js under `/_nebula`, and each route returns an `HTMLResponse`.
- `POST /counter/increment` returns only the `Counter` fragment, which htmx swaps in:

  ```sh
  curl -X POST -H 'HX-Request: true' http://localhost:8080/counter/increment
  ```
