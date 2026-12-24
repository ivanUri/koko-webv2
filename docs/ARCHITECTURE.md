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

The project registry is a single authoritative static Zig catalog shared by
the homepage, ecosystem, project detail views, architecture and JSON API.
The ordered groups represent the public portfolio:

| Group | Projects |
|---|---|
| Flagship | Koko Core (execution), KokoW (application), KokoB (storage), Koko IDL (compiler and contracts) |
| Developer Tools | Koko SDK, Koko Observatory |
| Libraries & Protocols | Koko WebSocket, Koko MCP, Koko Markdown, Koko V8 |
| Applications | KokoWatch (in development) |
| Research & Labs | Koko Captcha (experimental) |

The catalog excludes internal website repositories, forks and unrelated
projects. Group labels and roles are editorial classifications, not verified
release or integration status. Benchmark and release evidence must carry
source revisions and verification dates. Never invent a maturity score.
Existing project slugs and the JSON array response shape remain stable;
group labels reflect the new taxonomy and role/status/documentation are
additional fields. Update the project sitemap when adding a project.

## Rendering and security

Server-side HTML is sufficient for navigation and project discovery. Optional
TypeScript may enhance interactions; use progressive enhancement. Do not create
a frontend framework. Presentation uses KokoW's pinned comptime template engine.
Typed view models render directly to a Writer; ordinary values are escaped, raw
fragments require TrustedHtml, and href/src/action values require SafeUrl.
Preserve a bounded request arena; no cross-request borrows.
Static asset routes use KokoW's allowlisted embedded bundle.

Page content is fixed for the life of the process, so startup renders every
registered page once into KokoW's `web.assets.Store`. Requests are answered
from those bytes with ETags and gzip; stylesheet, script and font URLs carry a
content version and are cached as immutable. A page that fails to render stops
startup. One middleware serves the store and applies the security and robots
headers to every routed response, including assets and crawler resources.
Content that changes at runtime must be kept out of the store.

## Dependency strategy

KokoW is pinned as a Git submodule (exact gitlink), path dependency.
Do not copy or fork framework primitives into this app. Report missing generic
capabilities upstream. Koko IDL is optional at build time when typed contracts
are needed; it is not a JS compiler. KokoB is optional for archival snapshots,
not required for rendering. Markdown is not a general Markdown-to-HTML engine.

## Deployment

One executable behind a TLS reverse proxy when production gates pass.
The server indexes as production unless started with `--preview`. Do not add
PostgreSQL, queues, authentication or distributed infrastructure without an
actual application requirement.

## V1 visual and interaction parity

The native SSR frontend uses the same typography roles as V1: locally
embedded Inter for prose, variable JetBrains Mono for code/labels, and
Geist Pixel Line for all heading levels, including the landing hero.
Inter and JetBrains Mono use the Google Fonts source families used by V1;
the original build artifacts of V1 were not available, so the exact font
file revisions from that deployment are not asserted. Dark mode remains the V1 default.
The shared shell uses a 1280px container, 16/24/32px responsive gutters,
and a sticky header with a native disclosure menu. The hero canvas and grid
are full viewport width; only the content wrapper is constrained. Flagship
projects use a single separator-divided architecture list.

`frontend/scripts/site.js` is optional progressive enhancement (no React,
Next.js, or third-party runtime): ASCII wave, active navigation, steps,
SDK code tabs, clipboard, expandable documentation, historical API filters
and pagination, benchmark metric filters and blog category links. The
original static content remains readable without scripting. All assets are
embedded and allowlisted; CSP permits only same-origin scripts and fonts.
The compatibility and benchmark dashboards still use checked-in historical
snapshots, not current runtime results.

## Homepage editorial layout

The landing route introduces the ecosystem in the V1 visual language: a
centered full-width ASCII hero, a shared four-foundation navigation strip and
four editorial rows with decorative ASCII illustrations. The compact grouped
directory sits beside the interactive SDK example (the real SDK, not illustrative
packages from the design mockup). Historical evidence, quickstart and engineering
notes remain accessible below. Project links and classifications come from the
same domain catalog as the ecosystem page. Other routes and visual tokens remain
unchanged. Static homepage sections are embedded from
`src/presentation/content/home/`. UI smoke tests capture native-rendered desktop
and mobile screenshots as a CI artifact for visual review.

## Dedicated project detail pages

The KokoW detail route (`/projects/web-framework`) uses a checked-in native HTML
fragment and scoped CSS. The code panel is a documented route example, not an
embedded execution environment. The architecture diagram separates optional
build-time IDL/HTTP generation from native dispatch, and the Koko Web V2 showcase
links to the actual homepage and source. No new frontend dependencies or runtime
requests are introduced. Core and KokoW section navigation share the optional
scroll-location enhancement while their anchors remain usable without JavaScript.

The KokoB detail route (`/projects/storage`) uses the same native layout and
shared section navigation, with a storage-specific HTML/CSS revision diagram.
The five unique chunks and nine references are an illustrative example, not a
measurement. CLI snippets and the development scope are sourced from the KokoB
repository; the page makes no production durability or throughput claim.

The Koko IDL detail route (`/projects/idl`) uses the shared native layout,
with a CSS-only compiler blueprint, staged pipeline, type-mapping example and
integration diagram. The WebIDL source and CLI commands are from koko-idl;
the simplified Zig signatures are illustrative, not literal generator output.
Engine-specific conformance and Core adapter integration are separate gates.

The Koko V8 detail route (`/projects/v8`) renders a native bridge blueprint,
a selected excerpt of the repository smoke test, a conceptual ownership
diagram and a native build/distribution flow. It describes the documented
experimental migration, not verified releases or browser sandbox guarantees.
No new runtime assets or frontend dependencies are needed.

Documentation now has an ecosystem hub at `/docs` and scoped Core/SDK
indexes at `/docs/projects/core` and `/docs/projects/sdk`. The 26 existing
articles keep their original canonical URLs and section anchors; the registry
assigns each to one project for contextual navigation. Global search includes
project metadata and existing article titles/descriptions. Scoped search is
restricted to the selected project's local articles. Other known project
documentation routes redirect to their trusted repository until local guides
exist; they do not create indexable placeholder pages.
