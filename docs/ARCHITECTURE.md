# Architecture — native modular monolith

## Decision

One repository, one deployable KokoW process, independent frontend and backend
modules, not two network services. Keep GitHub/document fetches out of request
handlers. SSR reads approved, versioned content snapshots. No Node.js runtime.

| Boundary | Owns | Depends on |
|---|---|---|
| src/domain | project identities and invariants | Zig std |
| src/application | catalog/query use cases | domain |
| src/presentation | HTML rendering and view models | application |
| frontend | HTML layouts, CSS, future optional TS modules | static interface |
| src/interfaces/http | HTTP routes, response policy | application, presentation, KokoW |
| src/main.zig | composition, listener, shutdown | HTTP adapter, KokoW |
| scripts | build-time data sync and validation | GitHub API / approved source |

The sample registry is a single authoritative static Zig catalog. Project
status, benchmark and release evidence are separate from descriptions and
must carry source revision and verification dates. Never invent a maturity score.

## Rendering and security

Server-side HTML is sufficient for navigation and project discovery. Optional
TypeScript may enhance interactions; use progressive enhancement. Do not create
a frontend framework. Current fragment renderer accepts trusted static strings
only; external data requires context-specific escaping and explicit sanitization
before being rendered. Preserve a bounded request arena; no cross-request borrows.
Static asset routes use KokoW's allowlisted embedded bundle.

## Dependency strategy

KokoW is pinned as a Git submodule (exact gitlink), path dependency.
Do not copy or fork framework primitives into this app. Report missing generic
capabilities upstream. Koko IDL is optional at build time when typed contracts
are needed; it is not a JS compiler. KokoB is optional for archival snapshots,
not required for rendering. Markdown is not a general Markdown-to-HTML engine.

## Deployment

One executable behind a TLS reverse proxy when production gates pass.
Public indexing and migrations are blocked in this foundation. Do not add
PostgreSQL, queues, authentication or distributed infrastructure without an
actual application requirement.
