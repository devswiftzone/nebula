# Contributing to Nebula

Thanks for helping. Bug reports, documentation fixes and pull requests are all
welcome. For a larger change, such as a new product or a change to the public
API, open an issue first so we can agree on the shape before you write it.

## Set up

You need Swift 6.2 or later, on macOS 14+ or Linux.

```sh
git clone https://github.com/devswiftzone/nebula.git
cd nebula
swift build
swift test
```

The examples are separate packages that use the repository through a local path:

```sh
swift run --package-path Examples/VaporDemo        # http://localhost:8080
swift run --package-path Examples/HummingbirdDemo  # http://127.0.0.1:8080
```

## Before you open a pull request

CI runs the same checks, on Linux and macOS:

```sh
swift build
swift test
swift build --package-path Examples/VaporDemo
swift build --package-path Examples/HummingbirdDemo

swift format lint --strict --recursive \
  Package.swift Tests Examples/*/Sources \
  Sources/Nebula Sources/NebulaVapor Sources/NebulaHummingbird Sources/NebulaUI \
  Sources/NebulaIcons Sources/NebulaIconsGenerator Sources/nebula-icons Plugins \
  Sources/NebulaAssets/NebulaAssets.swift Sources/NebulaAssets/NebulaRuntimeSource.swift

# Documentation (the DocC plugin is only added when NEBULA_DOCS is set)
NEBULA_DOCS=1 swift package generate-documentation --target Nebula --warnings-as-errors
```

`swift format format --in-place` with the same paths fixes most lint issues.

## Guidelines

- `Nebula` and `NebulaUI` have no dependencies and do not import Foundation. Keep it
  that way; framework-specific code belongs in `NebulaVapor` or `NebulaHummingbird`.
- Document every public declaration with `///`, and add a test for every
  behaviour change.
- Text and attribute values must always be escaped. Only `RawHTML` writes
  markup as is.
- Do not edit `Sources/NebulaAssets/Generated/` or `Sources/Nebula/ScriptVersions.swift`
  by hand. Run `scripts/update-assets.sh [htmx-version] [alpine-version] [htmx-sse-version]` instead,
  and update `THIRD_PARTY_LICENSES.md` if the licences changed.
- NebulaIcons holds no icons: apps generate theirs with `swift package nebula-icons`.
  To regenerate the demo's, run it in `Examples/DemoPages`. Keep `NebulaIconsGenerator`
  free of Foundation and network code, so its tests run offline.
- Changes to `NebulaVapor` must build with Vapor 4 and with the `Vapor5` trait.
  CI checks both.
- Add a line to `CHANGELOG.md` under **Unreleased**.

## Code of conduct

This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md). By taking
part you agree to follow it.
