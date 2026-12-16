# Changelog

All notable changes to this project are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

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

[Unreleased]: https://github.com/devswiftzone/nebula/compare/0.1.1...HEAD
[0.1.1]: https://github.com/devswiftzone/nebula/compare/0.1.0...0.1.1
[0.1.0]: https://github.com/devswiftzone/nebula/releases/tag/0.1.0
