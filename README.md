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
