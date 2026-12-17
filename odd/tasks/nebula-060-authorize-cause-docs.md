# Nebula 0.6.0 — preserve authorize error cause + fix ServerActions.md security examples

Post-0.5.0 polish pass the user approved ("hazlo" over the proposal: preserve the authorize
error cause and correct the ServerActions.md examples). Top documented follow-ups:
F12/F18/F21 (cause erased to bare 403) and F10/F11/F14/F15 (doc examples teach unsafe patterns).

## Specs

- S1 — User approved (verbatim proposal accepted with "hazlo"): "preservar la causa del error de authorize". Frozen design (architect): `ActionError.forbidden` gains a cause — `case forbidden(action: String, cause: String?)`; policy denial (`authorize` returns false) passes `nil`; a thrown error passes `String(describing: error)` (keeps Sendable + Equatable trivial; typed causes would break both). HTTP behavior UNCHANGED: both integrations still answer 403 with no effects; HX-Request gate still first; authorize still before input conversion. Source-breaking for exhaustive switches/patterns over ActionError (pre-1.0, noted in CHANGELOG like 0.5.0 did).
- S2 — User approved: "corregir los ejemplos de ServerActions.md". The security examples must not teach: (a) unscoped broadcast of per-user data after an owner check (F11 — derive and pass the owner's scope to send), (b) authorization computed from a second independent parse of the raw input (F14 — show ownership checked in the action on the converted input, with authorize as the authentication/coarse gate, or one shared parse; state the constraint), (c) Hummingbird authorize that only authenticates while Vapor checks ownership (F10/F15 — both snippets check the same thing). LiveUpdates.md guidance stays consistent.
- S3 — Version 0.6.0 (SemVer pre-1.0: source-breaking ActionError case change bumps minor), CHANGELOG entry + version bumps README ×2 / GettingStarted / Vapor.
- S4 — Tests pin: thrown authorize error → forbidden carries its description; policy denial → cause nil; 403/no-effects/gate-order unchanged in both integrations; existing suites green.

## Tasks

- T1 (S1, S2, S4) — cause preservation + docs examples + tests. Route: worker, worktree .worktrees/polish, branch feat/060-polish. Risk: item 3 (public ActionError contract). Commit: —
- T2 (S3) — CHANGELOG 0.6.0 + version bumps + release commit. Route: inline. Commit: —

## Log

- L1 (user, verbatim): "hazlo" — approving the offered post-0.5.0 pass ("preservar la causa del error de authorize y corregir los ejemplos de ServerActions.md") plus worktree cleanup.
- L2 (cleanup done): worktrees t1/t23/t4/sec removed; merged local branches deleted (feat/045-*, feat/0.4.5-benchmark-controls, feat/050-live-scopes, feat/security-hardening); main at cbb24c2 (0.5.0 delivered).
- L3 (design rationale): String cause keeps Equatable/Sendable synthesized and tests' #expect(throws:) style working; typed (any Error) would break both. 403 contract preserved — diagnosability improves without changing observable HTTP behavior.