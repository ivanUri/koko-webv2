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
React or Next.js runtime. The starter listens on loopback, is marked noindex
and is not a production deployment. The Zig build and test gates remain
unverified until executed on the required toolchain.

See [architecture](docs/ARCHITECTURE.md), [migration](docs/MIGRATION.md) and
[roadmap](docs/ROADMAP.md).

## V1 route migration

The native app preserves legacy routes and adds ecosystem, architecture and
roadmap. Original V1 route and stylesheet sources live in the migration
reference and legacy styles folders; the runtime uses native HTML and CSS,
not Tailwind processing or Next.js. Original articles and docs are historical
snapshots; dashboard data is not live. Check docs/MIGRATION.md before deployment.
