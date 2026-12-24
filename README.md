# Koko Web V2

The native website for the Koko ecosystem. A modular monolith: KokoW serves
HTML, CSS and a read-only JSON project catalog in a single Zig process.

## Development

```sh
git clone --recurse-submodules https://github.com/ivanUri/koko-webv2.git
cd koko-webv2
zig build test
zig build run -- 8080
```

Toolchain: Zig 0.17.1, matching the pinned KokoW submodule. No Node.js,
React or Next.js runtime. The server listens on loopback and defaults to production indexing. Serve the public origin behind the configured HTTPS proxy.
For local or staging deployments that must not be indexed, run
`zig build run -- 8080 --preview`. The old explicit production flag is accepted for compatibility.
See [technical SEO and release checks](docs/SEO.md). On Windows x64 with Zig
0.17.1, the Debug and ReleaseSafe test gates pass 17/17 against the pinned KokoW
commit `5931b5b`, and the SEO and Chrome smoke checks pass. Set
`KOKO_WEB_BINARY` and `CHROME_BIN` to point the checks at other paths.

## Publishing an article

Add one entry to `src/domain/posts.zig` and its body as
`src/presentation/content/blog--<slug>.html`. Routes, the blog index, metadata,
sitemap, feed and llms.txt follow from that entry. Then list the URL and the new
post count in `migration/route-manifest.json`.

See [architecture](docs/ARCHITECTURE.md), [migration](docs/MIGRATION.md) and
[roadmap](docs/ROADMAP.md).

## V1 route migration

The native app preserves legacy routes and adds ecosystem, architecture and
roadmap. Original V1 route and stylesheet sources live in the migration
reference and legacy styles folders; the runtime uses native HTML and CSS,
not Tailwind processing or Next.js. Original articles and docs are historical
snapshots; dashboard data is not live. Check docs/MIGRATION.md before deployment.

## Public ecosystem

Four flagship projects (Koko Core, KokoW, KokoB and Koko IDL) anchor the
site. Developer tools, libraries and protocols, applications and research
follow in separate groups. Edit `src/domain/projects.zig` to update the
catalog used by the homepage, ecosystem, project pages and JSON API.
The original V1 routes remain available; the public website repository
itself is not listed as an ecosystem product.
