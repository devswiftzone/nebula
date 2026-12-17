# Nebula 0.5.0 — security hardening: scoped Live channels + declarative action authorization

Item 1 of the user's next-step order, after 0.4.5 delivered. Closes the broadcast-to-everyone
Live model with opt-in connection scopes, and adds per-action declarative authorization.
Identity stays delegated to the host framework (Vapor/Hummingbird); no tokens or crypto in the package.

## Specs

- S1 — User approved: "Sí, scopes como se propuso". Frozen design: `LiveHub.connect(scope: String? = nil)`; clients carry a scope; `send(_ event:, to scope: String? = nil)` — a scoped send reaches ONLY connections of that scope, an unscoped send reaches ONLY public (nil-scope) connections and never scoped ones; default behavior (all-public connect + unscoped send) stays exactly as today (`hubSendsToEveryClient` must keep passing). `serveLive(hub:scope:)` takes a per-framework closure deriving the scope from the request/session: Vapor `(Request) async throws -> String?`, Hummingbird `(Request, Context) async throws -> String?`, default `{ nil }`. `LiveChannel` and the wire protocol unchanged; scope is server-side only.
- S2 — User approved: "Sí, authorize por acción". Frozen design: `authorize:` parameter on `Action` — `@Sendable (ActionContext) async throws -> Bool`, default allow (opt-in). Evaluated at dispatch BEFORE input conversion and before the action runs; `false` or a thrown error → 403 with no effects, in both integrations. Existing actions (incl. all demo actions) compile and behave unchanged.
- S3 — Docs: security section in `LiveUpdates.md` (broadcast model, anyone can connect to the live path, how scopes close it, session-derived scope examples per framework); `ServerActions.md` security section updated for `authorize:` (HX-Request CSRF framing stays).
- S4 — User chose version: "0.5.0". Release 0.5.0 (SemVer, Keep a Changelog), version bumps in README/GettingStarted/Vapor docs.
- S5 — Tests pin both surfaces in BOTH integrations: scope isolation (scoped send reaches only its scope; unscoped never reaches scoped; default broadcast unchanged) and authorization (403 before run, no state change on denial, allow-path unchanged). Test-first: RED observed per rule.

## Tasks

- T1 (S1, S3-live, S5-live) — Live scopes: core + Vapor/HB `serveLive(scope:)` + tests + LiveUpdates.md security section. Route: worker, worktree .worktrees/sec, branch feat/050-live-scopes. Risk: item 2 (security). Commit: —
- T2 (S2, S3-actions, S5-actions) — `Action.authorize` + dispatch checks in both integrations + tests + ServerActions.md. Route: worker, same worktree AFTER T1 commits (shared files: NebulaVapor.swift, NebulaHummingbird.swift, integration test files — not parallelizable). Risk: item 2 (security). Commit: —
- T3 (S4) — CHANGELOG 0.5.0, version bumps, release commit. Route: inline. Commit: —

## Log

- L1 (user, verbatim, original order): "primero vamos a hacer el 2 lo del benchmark y el 3 para que siga en las versiones en la version 0.4.x y luego el 1"
- L2 (user, verbatim, design approval): "Sí, scopes como se propuso" / "Sí, authorize por acción" / "0.5.0".
- L3 (evidence, explorer map): LiveHub.connect() takes no identity (Live.swift:175), send fans out to every client (:206-209); Vapor serveLive discards Request (NebulaVapor.swift:295-302), HB discards request+context (NebulaHummingbird.swift:144-166). ActionRegistry.run (Action.swift:224) is the dispatch chokepoint; Vapor 403 HX-Request check NebulaVapor.swift:370-372, HB NebulaHummingbird.swift:216; typed identity via context.request (Vapor :406-411) / requestContext(as:) (HB :289-291). No identity code in package (docs only). LiveUpdates.md has no security section. Tests pinning today: hubSendsToEveryClient (LiveTests.swift:43), refusesActionsFromOtherClients (Vapor :253, HB :183). Demo actions all ignore context.
- L4 (decision): T1 and T2 share NebulaVapor.swift/NebulaHummingbird.swift/integration test files → sequential workers in one worktree, never parallel. 0.4.5 tracking note L10 rides with this feature's first docs commit.