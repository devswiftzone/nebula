# Nebula 0.4.5 — rendering benchmark + DatePicker/TextEditor/form-validation integration

Continuation of the 0.4.x line: a public rendering benchmark backing the README speed claim,
then the missing SwiftUI-style controls and validation/form-style convergence.
Security hardening (Live channels, action authorization) is explicitly deferred to a later feature.

## Specs

- S1 — User: "primero vamos a hacer el 2 lo del benchmark". Approved scope (assistant proposal the user accepted): "El claim \"Fast, straight to UTF-8 bytes\" del README no tiene benchmarks que lo respalden. Un benchmark público lo convierte de marketing en argumento." README claim being backed: "**Fast.** Pages render straight to UTF-8 bytes, with no `String` in between." Browser-test portion of item 2 is NOT in scope ("lo del benchmark" only).
- S2 — User approved item 3: "Los que un usuario de SwiftUI espera y no están: `DatePicker`, `TextEditor`" — new NebulaUI controls following existing control conventions, with tests and demo showcase.
- S3 — User approved item 3: "la integración de la validación de `FormField` (0.2.0) con los estilos de formulario nuevos (`formStyle`, 0.4.4) — hoy son dos mundos que deberían converger." Validation errors must render correctly under `.grouped` and `.columns` form styles.
- S4 — User: "para que siga en las versiones en la version 0.4.x" — next release is 0.4.5 (SemVer, Keep a Changelog), not 0.5.0.
- S5 — User: "y luego el 1" — security hardening (item 1: Live per-user channels, declarative action authorization) runs AFTER this feature, as its own tracked feature. Out of scope here.

## Tasks

- T1 (S1) — Rendering benchmark: standalone SwiftPM executable (no new package deps) measuring Nebula byte rendering vs a String-based baseline; document how to run + results. Route: TBD post-map. Commit: —
- T2 (S2) — `DatePicker` control in NebulaUI (+ tests, demo showcase). Route: TBD post-map. Commit: —
- T3 (S2) — `TextEditor` control in NebulaUI (+ tests, demo showcase). Route: TBD post-map. Commit: —
- T4 (S3) — FormValidation/FieldErrors integration with `formStyle` `.grouped`/`.columns` (+ tests, demo settings page). Route: TBD post-map. Commit: —
- T5 (S4) — CHANGELOG 0.4.5 entry, README/docs updates, release prep on feature branch. Route: inline. Commit: —

## Log

- L1 (user, verbatim): "primero vamos a hacer el 2 lo del benchmark y el 3 para que siga en las versiones en la version 0.4.x y luego el 1"
- L2 (context): items 2 and 3 refer to the assistant's next-step proposal (benchmark backing the speed claim; DatePicker/TextEditor/validation-formStyle convergence; item 1 = security hardening of actions/Live). User picked benchmark-only from item 2.
- L3 (evidence): local toolchain Swift 6.4.3 aarch64-linux; CI runs `swift build` + `swift test` on Swift 6.2/latest, Vapor5-trait job, swift-format lint --strict on Package.swift, Tests, Examples/*/Sources.