# Roadmap and release gates

- P0: native foundation, architecture and project registry. Run Zig format,
  build and HTTP tests on the pinned revision; verify browser rendering and
  responsive behavior. The source is implemented, not yet build-verified.
- P1: migrate approved V1 content, docs/blog, historical benchmarks and
  compatibility evidence. Add GitHub build-time synchronization with explicit
  repository allowlists, bounded payloads, schema validation, stable output and
  stale-on-failure behavior. Do not expose tokens or private data. Implement
  reviewable snapshots and a project detail page with source-linked evidence.
- P2: production deployment and SEO parity; validate security headers, TLS,
  status codes, accessibility, cache policy, load, lifecycle and rollback.
  Remove staging noindex only after these gates pass. Add typed contract
  generation or KokoB only where a concrete use case demands them.

Record commands, actual results, revision and platform. A CI configuration or
source implementation is not verification.
