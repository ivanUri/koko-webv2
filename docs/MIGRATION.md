# V1 migration

Source: private ivanUri/koko-web, tree c0b9df9dd09031b6459045ebcb0646e3de56a92a.
A direct authenticated Git clone was unavailable; selected source files were
retrieved through the authorized GitHub connector and compared using Git blob IDs.
V2 is public: do not commit V1 private raw content or unpublished evidence without
review and authorization. V1 remains untouched.

| V1 route scope | V2 owner | State |
|---|---|---|
| /, /core, /sdk, /observatory | presentation | foundation routes implemented; verify parity |
| /docs and /docs/:slug | content + presentation | migrate after approval |
| /blog, /blog/:slug, /blog/category/:slug, /feed.xml | content + presentation | migrate after approval |
| /benchmarks, /compatibility | evidence snapshots | migrate verified data only |
| /features, /how-it-works, /use-cases, /compare | presentation | migrate relevant content |
| /changelog, /status | evidence snapshots | implement |
| /security, /license | policies | review each project's license |
| /sitemap.xml, /robots.txt, canonical and OG metadata | HTTP/presentation | release gate; staging robots disallow |

Production indexing is enabled by default. Run with `--preview` on staging until legacy URLs resolve with equivalent content or intentional redirects; audit canonical, sitemap, internal links, original slugs, publication dates and feeds.

## Route migration batch

Complete V1 file snapshot: 167/167 blob identities verified, no Git history.
V1 route source is retained under migration/v1-router, both CSS files under
frontend/styles/legacy. Native SSR resolves all original route families,
including static blog/docs slug catalogs, RSS, sitemap and a static PNG social
card. The sidebar, navigation and footer preserve legacy destinations alongside
new ecosystem pages. Compatibility displays 1,204 historical inventory rows and
benchmark tables retain captured date and source revision; they are not current
measurements. The original chart/filter/React behavior is not copied verbatim;
native tables and details replace the dashboard interactions.

The previously migrated V1 blog articles have been removed; six new evergreen
KokoW articles are now published from native content. The blog and
category shells remain available for future approved content. Before a public
deployment, audit links, metadata, content accuracy, rendering and accessibility.

The immutable SEO/support resources (`feed.xml`, `sitemap.xml`, `llms.txt` and
`robots.txt`) now use the same allowlisted embedded asset bundle as CSS, JS,
fonts and icons. They carry explicit media types, bounded revalidation ETags,
HEAD behavior and conditional `304 Not Modified` handling. Preview is an explicit opt-in and retains noindex; test the default production mode before deployment.

## Native template engine integration

The KokoW main branch is pinned to the rendering-engine commit used by this
application. src/presentation/templates/ now owns the typed layout,
homepage, ecosystem/catalog, project-detail, architecture and legacy-shell
templates. Catalog data is transformed into immutable compile-time view models
with checked SafeUrl values; no request path rebuilds the catalog view model or
parses template source. The
architecture page uses streaming SSR, while buffered routes keep the existing
Response.html contract. The static content fragments remain embedded and
trusted because they are checked-in application assets.

The repeatable rendering comparison is zig build render-bench; its measured
Windows result is recorded in the progress ledger with the toolchain and
iteration count.

Measured 2026-12-22 on Windows x64 with Zig 0.17.1, 10,000 iterations. The
benchmark checks output equality for buffered/streaming small renders and
reports static embedded, nested component, large embedded docs and four-worker
concurrent cases. One representative run produced: small baseline 23 bytes,
p50/p95/p99 1500/2800/3100 ns, 634,960 RPS; direct template 23 bytes,
1600/2900/3200 ns, 593,940 RPS; static embedded 41 bytes,
1300/2700/3000 ns, 690,903 RPS; home catalog 335 bytes,
3300/4700/5000 ns, 291,951 RPS; large docs 4,310 bytes,
2200/3800/5200 ns, 411,575 RPS; nested template 183 bytes,
3300/4700/5000 ns, 290,903 RPS; streaming 23 bytes,
4100/5800/7300 ns, 233,561 RPS; concurrent x4 23 bytes,
11400/42800/64900 ns, 236,165 RPS. Results are machine-local, not an SLA.

## KokoW integration verification — 2026-12-23

The `vendor/kokow` gitlink is pinned to KokoW `b0bae9a` after the runtime core,
Koko-IDL artifact synchronization and listener-admission stabilization batches.
On Windows x64 with Zig 0.17.1, both local application gates passed:

| Command | Result |
|---|---|
| `zig build test --summary all` | PASS: 5/5 tests |
| `zig build -Doptimize=ReleaseSafe test --summary all` | PASS: 5/5 tests |
| `node scripts/check-browser.mjs` | BLOCKED: `google-chrome` is not installed on this host |

The browser result is an environment limitation, not a passing claim. The
submodule update is independent of the existing untracked `zig-pkg/` directory
in this worktree, which was preserved unchanged.
