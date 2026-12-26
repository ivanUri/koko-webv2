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

`zig build run` takes the next free port when the requested one is busy (up to
20 tries) and logs the address it uses. A deployed server must not move: run the
built `koko-web <port>` binary, which keeps that port and exits with an error if
it is busy. Point the reverse proxy at that port.

```sh
zig build -Doptimize=ReleaseSafe
./zig-out/bin/koko-web 8080
```

Setup notes:

- Install [Zig 0.17.1](https://ziglang.org/download/) and confirm with `zig version`.
- Cloned without submodules? Run `git submodule update --init`.
- Content, CSS and JavaScript are embedded at build time: restart
  `zig build run` to see a change.
- On Windows, stop the running server before rebuilding.
- The CI checks need Node.js 22, and the browser check needs Chrome:
  `node scripts/check-migration.mjs`, then `zig build`,
  `node scripts/check-seo.mjs` and `node scripts/check-browser.mjs`.

Toolchain: Zig 0.17.1, matching the pinned KokoW submodule. No Node.js,
React or Next.js runtime. The server listens on loopback and defaults to production indexing. Serve the public origin behind the configured HTTPS proxy.
For local or staging deployments that must not be indexed, run
`zig build run -- 8080 --preview`. The old explicit production flag is accepted for compatibility.
See [technical SEO and release checks](docs/SEO.md). On Windows x64 with Zig
0.17.1, the Debug and ReleaseSafe test gates pass 18/18 against the pinned KokoW
commit `b6b34ec`, and the SEO and Chrome smoke checks pass. Set
`KOKO_WEB_BINARY` and `CHROME_BIN` to point the checks at other paths.

## Publishing an article

Add one entry to `src/domain/posts.zig` with its editorial deck and its body
fragment as `src/presentation/content/blog--<slug>.html`. The shared detail
layout renders the H1, author, date, reading time, topic sidebar and related
articles from the registry. Use unique, stable IDs on each plain-text H2
(e.g. `<h2 id="architecture">Architecture</h2>`) for the server-rendered section
navigation; omit the outer article element and header from the fragment.
Routes, the blog index, metadata,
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

## Benchmark reports

The ecosystem benchmark hub is generated from `benchmarks/catalog.json` and
`benchmarks/runs.json`. Each run has project, source, revision, capture time,
build, environment, status, workloads and metric rows; the August 2026 Core
archive is preserved and labeled historical. Projects without imported results
remain accessible but noindex. See `/benchmarks/methodology`.

To publish another measured run, append its validated data to the JSON file,
run `node scripts/generate-benchmarks.mjs`, commit the JSON and generated HTML
and Zig registry together, then rebuild. CI verifies deterministic output with
`node scripts/generate-benchmarks.mjs --check`. No Node runtime is required.
