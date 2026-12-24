# Technical SEO

Rendering and discovery primitives are provided by the vendored `kokow.web.seo`
module. This application keeps its compile-time content registry in
`src/seo/metadata.zig` and a small runtime adapter for static resources, plus ecosystem-specific llms.txt grouping and ARD discovery. Do not
reintroduce a second head/sitemap/feed implementation here.

The native Zig server defaults to production mode. Builds do not publish, index or
submit anything automatically.

## Test both deployment modes

From the repo root:

```sh
zig build
node scripts/check-seo.mjs
```

The SEO smoke test launches the real executable twice on loopback ports
18081/18082, once with the explicit preview flag and once with no mode flag. It
checks the migrated URLs and current project inventory, server-rendered
metadata, canonical URLs, JSON-LD, robots response headers and meta tags,
sitemap, RSS publication dates, missing-page status and query URL canonicalization.
It does not make external HTTP requests. Legacy editorial warnings are
reported separately from failed release gates.

## Release

```sh
zig-out/bin/koko-web 8080
```

Use the default production mode for the canonical
origin `https://kokoio.com`. Configure the TLS reverse proxy for that origin,
redirect obsolete hostnames/HTTP to the canonical HTTPS origin, and preserve
existing public routes. Do not expose staging with production settings; use `zig-out/bin/koko-web 8080 --preview` (or `zig build run -- 8080 --preview`). Use
authentication on staging if content is confidential: robots directives are
not access control. Preview HTML remains noindex; do not use a blanket crawl
block that prevents crawlers from seeing that directive.

Before switching the production deployment:

- Pass the native matrix CI and SEO smoke test; review legacy link/heading warnings.
- Confirm the content, metadata and canonical URL are present in real SSR
  responses on the public origin; ensure preview-only noindex headers did not
  leak into the proxy configuration.
- Verify redirects, error responses and both access and canonical protocols.
- Verify the generated sitemap and RSS are publicly accessible; compare them
  with the previous deployment. Empty topic pages remain navigable but excluded
  from the production sitemap and indexing.
- Review live PageSpeed Insights / field Core Web Vitals separately; CI proves
  technical output, not real-world latency, crawler behavior or ranking.
- Submit the sitemap in verified Google Search Console and Bing Webmaster Tools
  when appropriate and monitor coverage, canonical selection and crawl errors.

Search indexing is not guaranteed by metadata or sitemap generation. No
submission, external analytics or deployment credentials are included in CI.

## Agent discoverability and accessibility

Production serves a grouped, registry-derived `/llms.txt` with canonical indexable links and an ARD 1.0 manifest at both `/.well-known/ard.json` and `/.well-known/ai-catalog.json`. The manifest advertises only the actual read-only documentation index and RSS feed, not a nonexistent MCP server. Preview serves an empty catalog and noindex headers. The CSP allows same-origin connections only; other restrictive directives remain in force.

`node scripts/check-browser.mjs` verifies same-origin discovery fetches and named interactive accessibility-tree nodes on representative routes. `node scripts/check-lighthouse.mjs` generates actual SEO, accessibility and agentic-browsing JSON reports in `lighthouse-reports/` using pinned Lighthouse 13.8.0 (Node 22 and Chrome 150+ required). CI uploads those diagnostic reports; the Lighthouse step is initially non-blocking because the category and ARD schema versions evolve independently. Native SEO and browser checks remain required. No new production dependency.

## Core detail URL

The dedicated Core project detail retains the published V1 route `/core` as
its only indexable canonical URL. `/projects/core` (including a trailing slash)
returns a permanent 308 to `/core`. Homepage and ecosystem links use the canonical
route, while the JSON project catalog retains the existing `core` slug. Other
project detail URLs and metadata remain unchanged.
