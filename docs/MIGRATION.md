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

No-index remains on until all legacy URLs resolve with equivalent content or
explicit intentional redirects; audit canonical, sitemap, internal links,
original slugs, publication dates and feeds. No domain cutover yet.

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

Published V1 blog articles were selected by the published manifest rather
than copying private unpublished content. Production SEO cutover is still
blocked; audit links, metadata, content accuracy, rendering and accessibility.
