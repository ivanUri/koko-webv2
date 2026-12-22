# Roadmap and release gates

- P0: native foundation, architecture, project registry and KokoW compile-time
  HTML rendering integration. Source, format, build, application tests and
  local HTTP smoke are verified on Windows x64 with Zig 0.17.1; browser
  screenshot/responsive review and production deployment remain release gates.
- P1: migrate approved V1 content, docs/blog, historical benchmarks and
  compatibility evidence. Add GitHub build-time synchronization with explicit
  repository allowlists, bounded payloads, schema validation, stable output and
  stale-on-failure behavior. Do not expose tokens or private data. Implement
  reviewable snapshots and a project detail page with source-linked evidence.
- P2: production deployment and SEO parity; validate security headers, TLS,
  status codes, accessibility, cache policy, load, lifecycle and rollback.
  Remove staging noindex only after these gates pass. Add typed contract
  generation or KokoB only where a concrete use case demands them.

The rendering benchmark is available as zig build render-bench. It reports
actual p50/p95/p99 latency, output size, throughput and allocation counts for
static embedded bytes, small dynamic templates, nested components, large
embedded docs, buffered versus streaming output and four-worker concurrency.
It checks output equality for the equivalent small buffered/streaming cases;
results remain machine-local and are not an SLA.

Record commands, actual results, revision and platform. A CI configuration or
source implementation is not verification.
