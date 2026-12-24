const std = @import("std");
const w = @import("kokow");
const projects = @import("../domain/projects.zig");

/// The public origin is intentionally independent of request Host and preview URLs.
pub const origin = "https://kokoio.com";

pub const Kind = w.web.seo.Kind;

pub const Metadata = w.web.seo.Metadata;
pub const config = w.web.seo.Config{
    .origin = origin,
    .site_name = "Koko",
    .locale = "en_US",
    .image_path = "/opengraph-image",
    .feed_path = "/feed.xml",
    .sitemap_path = "/sitemap.xml",
    .feed_title = "Engineering Notes",
    .feed_description = "Published engineering notes",
};

/// Historical documentation descriptions retained from the v1 content sources;
/// no synthetic change timestamps.
const page_entries = [_]Metadata{
    .{ .path = "/", .title = "Koko — Native infrastructure for the web", .description = "Explore the Koko ecosystem: native web execution, applications, storage, interface contracts, and engineering projects built around Zig.", .kind = .website, .indexable = true },
    .{ .path = "/ecosystem", .title = "Ecosystem | Koko", .description = "Explore the Koko projects, from Core, KokoW, KokoB and Koko IDL to developer tools, libraries, applications and research.", .kind = .collection, .indexable = true },
    .{ .path = "/architecture", .title = "Architecture | Koko", .description = "Learn how Koko’s execution runtime, native web framework, versioned storage and interface contracts fit together.", .kind = .website, .indexable = true },
    .{ .path = "/blog", .title = "Engineering Blog | Koko", .description = "Evergreen engineering notes on KokoW, native web infrastructure, typed contracts and the Koko ecosystem.", .kind = .collection, .indexable = true },
    .{ .path = "/docs", .title = "Documentation | Koko", .description = "Explore documentation for each Koko ecosystem project, including native infrastructure, SDK guides, libraries and repository documentation.", .kind = .collection, .indexable = true },
    .{ .path = "/docs/projects/core", .title = "Koko Core Documentation | Koko", .description = "Browser runtime guides, CDP and MCP integration, architecture, benchmarks and native development workflows for Koko Core.", .kind = .collection, .indexable = true },
    .{ .path = "/docs/projects/sdk", .title = "Koko SDK Documentation | Koko", .description = "TypeScript SDK quickstarts, browser connections, page locators, extraction APIs and Playwright migration guides.", .kind = .collection, .indexable = true },
    .{ .path = "/core", .title = "A lightweight headless browser runtime for AI agents | Koko", .description = "Koko Core is an open-source browser engine built with Zig and V8 for JavaScript execution, CDP automation, crawling and structured web extraction.", .kind = .website, .indexable = true },
    .{ .path = "/observatory", .title = "Evidence-backed SPA runtime inspection | Koko", .description = "Koko Observatory is a developer tool in active development for inspecting JavaScript-rendered web applications and linking findings to observable runtime evidence.", .kind = .website, .indexable = true },
    .{ .path = "/use-cases", .title = "Browser runtime use cases for AI and developers | Koko", .description = "Explore practical workflows for AI agents, JavaScript-rendered content extraction, crawling and evidence-backed runtime inspection with Koko.", .kind = .website, .indexable = true },
    .{ .path = "/compare", .title = "Koko, Chromium and Lightpanda: choosing a browser runtime | Koko", .description = "Compare browser runtime design goals, compatibility and evaluation methods for Koko, Chromium and Lightpanda without unsupported performance claims.", .kind = .website, .indexable = true },
    .{ .path = "/changelog", .title = "Koko releases and engineering updates | Koko", .description = "Find authoritative release history, runtime development updates and compatibility information across the Koko ecosystem.", .kind = .website, .indexable = true },
    .{ .path = "/sdk", .title = "SDK | Koko", .description = "koko-sdk — TypeScript browser automation over direct CDP transport, with agent-friendly extraction APIs.", .kind = .website, .indexable = true },
    .{ .path = "/features", .title = "Features | Koko", .description = "Koko features — controlled browser execution, journey observability, agent extraction, profiles, and deterministic export for automation workloads.", .kind = .website, .indexable = true },
    .{ .path = "/how-it-works", .title = "How it works | Koko", .description = "Build Koko with Zig, start the CDP server, and automate with the SDK — three steps to programmable browsing.", .kind = .website, .indexable = true },
    .{ .path = "/benchmarks", .title = "Benchmarks | Koko", .description = "Detailed Koko browser runtime benchmark dashboard with latency, memory, CPU, network, DOM, and content-parity signals.", .kind = .website, .indexable = true },
    .{ .path = "/compatibility", .title = "WebIDL Compatibility | Koko", .description = "Explore Koko Runtime SPA Core Web API coverage, missing interfaces and implementation evidence.", .kind = .website, .indexable = true },
    .{ .path = "/status", .title = "Status | Koko", .description = "Koko project status, development focus, and what is production-ready today.", .kind = .website, .indexable = true },
    .{ .path = "/security", .title = "Security | Koko", .description = "How to report security vulnerabilities in Koko responsibly.", .kind = .website, .indexable = true },
    .{ .path = "/license", .title = "License | Koko", .description = "Koko is licensed under AGPL-3.0-only. What that means for users and contributors.", .kind = .website, .indexable = true },
    .{ .path = "/roadmap", .title = "Roadmap | Koko", .description = "The development priorities and planned work for Koko, with the distinction between shipped features and future goals.", .kind = .website, .indexable = true },
    .{ .path = "/docs/microbench", .title = "Microbench (local fixtures) | Koko", .description = "Koko vs Playwright Chromium on startup, navigation, and JS workloads.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/crawl-wikipedia", .title = "Wikipedia crawl | Koko", .description = "Real-world crawl benchmark: 100 Wikipedia articles at concurrency 8.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/reproduce", .title = "Reproduce locally | Koko", .description = "Commands to run Koko benchmarks on your machine.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/methodology", .title = "Methodology & limitations | Koko", .description = "How benchmarks are run, what they measure, and what they do not.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/why-not-chromium", .title = "Why not Chromium? | Koko", .description = "Why Koko builds a lightweight automation runtime instead of inheriting the full Chromium stack.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/architecture", .title = "Architecture layers | Koko", .description = "How Koko separates engine internals, runtime services, protocols, and public APIs.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/lifecycle", .title = "Lifecycle correctness | Koko", .description = "Navigation ordering, realm isolation, and teardown semantics that make automation reliable.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/multi-session", .title = "Multi-session runtime | Koko", .description = "Run isolated browser processes for crawl workers, agent pools, and scalable automation.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/requirements", .title = "Requirements (Zig, V8) | Koko", .description = "Toolchain and system dependencies for building Koko.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/build", .title = "Build from source | Koko", .description = "Compile the Koko browser runtime with Zig — for engine contributors, not everyday SDK users.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/code-check", .title = "code-check tests | Koko", .description = "Lifecycle tests, fingerprint suite, and site integration scripts.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/cdp-probes", .title = "CDP probes | Koko", .description = "Profile smoke probes and CDP debugging scripts with timeout budgets.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/contributing", .title = "Contributing | Koko", .description = "How to contribute to Koko, knowledge notes, and licensing.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/quickstart", .title = "Quick start | Koko", .description = "Install the SDK, launch or connect to Koko, and automate a page in minutes — no compiler required.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/sdk-quickstart", .title = "SDK quickstart | Koko", .description = "Connect to Koko and automate pages with the TypeScript SDK.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/agents-mcp", .title = "Agents & MCP | Koko", .description = "Use Koko as an AI agent browser through MCP in Cursor and other hosts.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/koko-fetch", .title = "koko-fetch CLI | Koko", .description = "Fetch pages and structured extracts from the terminal without writing automation scripts.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/cdp", .title = "CDP server | Koko", .description = "Chrome DevTools Protocol server for WebSocket automation clients.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/serve", .title = "Run CDP server | Koko", .description = "Launch Koko as a long-lived Chrome DevTools Protocol server.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/mcp", .title = "MCP tools | Koko", .description = "Model Context Protocol integration for AI agents in Cursor and other MCP hosts.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/lp-domain", .title = "LP CDP domain | Koko", .description = "Koko's custom CDP namespace for AI extraction and stable backend-node actions.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/profiles", .title = "Profiles & fingerprints | Koko", .description = "Browser profiles for consistent UA, Sec-CH-UA, canvas, WebGL, fonts, and cookies.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/browser-connect", .title = "Browser.connect() | Koko", .description = "Attach to a running CDP server or launch Koko with Browser.launch().", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/page-locators", .title = "Page & Locators | Koko", .description = "Playwright-style page methods, locators, and wait strategies.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/agent-apis", .title = "Agent extraction APIs | Koko", .description = "Token-efficient extraction, semantic trees, NodeHandle, and Google SERP workflows.", .kind = .documentation, .indexable = true },
    .{ .path = "/docs/playwright-migration", .title = "Playwright migration | Koko", .description = "API mapping from Playwright to Koko SDK and known gaps.", .kind = .documentation, .indexable = true },
    .{ .path = "/blog/what-is-kokow-native-zig-web-framework", .title = "What Is KokoW? A Native Zig Web Framework | Koko", .description = "Learn what KokoW is, how its native Zig architecture separates routing, contracts, lifecycle and integrations, and where it fits.", .kind = .article, .indexable = true, .published_at = "2026-12-25T00:00:00Z", .author = "Koko dev", .section = "Dev Story" },
    .{ .path = "/blog/kokow-explicit-http-routing", .title = "How KokoW Makes HTTP Routing Explicit | Koko", .description = "Learn how KokoW validates routes, resolves precedence, handles methods and keeps HTTP routing explicit as applications grow.", .kind = .article, .indexable = true, .published_at = "2026-12-25T00:00:00Z", .author = "Koko dev", .section = "Browser Engine" },
    .{ .path = "/blog/contract-first-apis-with-kokow", .title = "Contract-First APIs with KokoW and Koko IDL | Koko", .description = "How KokoW and Koko IDL separate service contracts, HTTP mapping and generated clients without coupling the runtime to a frontend.", .kind = .article, .indexable = true, .published_at = "2026-12-25T00:00:00Z", .author = "Koko dev", .section = "SDK" },
    .{ .path = "/blog/native-web-assets-and-server-rendering", .title = "Native Web Assets and Server-Rendered HTML with KokoW | Koko", .description = "Explore server-rendered HTML, explicit asset manifests and technical SEO in a native KokoW web application.", .kind = .article, .indexable = true, .published_at = "2026-12-25T00:00:00Z", .author = "Koko dev", .section = "Performance" },
    .{ .path = "/blog/lifecycle-and-resource-ownership-in-zig", .title = "Lifecycle and Resource Ownership in a Native Zig Server | Koko", .description = "Why KokoW treats startup, ownership, shutdown and resource lifetimes as first-class parts of a native web architecture.", .kind = .article, .indexable = true, .published_at = "2026-12-25T00:00:00Z", .author = "Koko dev", .section = "Dev Story" },
    .{ .path = "/blog/kokow-database-integrations", .title = "Database Integrations with KokoW: Keep Storage Replaceable | Koko", .description = "How KokoW provides a vendor-neutral database boundary for pools, transactions and migrations while keeping storage replaceable.", .kind = .article, .indexable = true, .published_at = "2026-12-25T00:00:00Z", .author = "Koko dev", .section = "Bug Stories" },
    .{ .path = "/blog/category/bug-stories", .title = "Bug Stories — Engineering Blog | Koko", .description = "Post-mortems and fixes — what broke, what we assumed, and what actually worked.", .kind = .collection, .indexable = true },
    .{ .path = "/blog/category/captcha-detection", .title = "Captcha & Detection — Engineering Blog | Koko", .description = "Bot detection, Google Search, trust tiers, and real-world gatekeeping.", .kind = .collection, .indexable = true },
    .{ .path = "/blog/category/fingerprint", .title = "Fingerprint — Engineering Blog | Koko", .description = "Canvas, WebGL, navigator, TLS, CreepJS parity, and antidetect signals.", .kind = .collection, .indexable = false },
    .{ .path = "/blog/category/performance", .title = "Performance — Engineering Blog | Koko", .description = "Benchmarks, crawl throughput, memory density, and measurement harnesses.", .kind = .collection, .indexable = true },
    .{ .path = "/blog/category/sdk", .title = "SDK — Engineering Blog | Koko", .description = "TypeScript SDK workflows, smoke tests, and agent-oriented APIs.", .kind = .collection, .indexable = true },
    .{ .path = "/blog/category/browser-engine", .title = "Browser Engine — Engineering Blog | Koko", .description = "DOM, CSS, layout, iframes, navigation, and engine-level behavior.", .kind = .collection, .indexable = true },
    .{ .path = "/blog/category/automation", .title = "Automation — Engineering Blog | Koko", .description = "CDP, input, scrolling, screenshots, and AI-driven automation.", .kind = .collection, .indexable = false },
    .{ .path = "/blog/category/research", .title = "Research — Engineering Blog | Koko", .description = "Papers, experiments, and notes from other browser projects.", .kind = .collection, .indexable = false },
    .{ .path = "/blog/category/dev-story", .title = "Dev Story — Engineering Blog | Koko", .description = "General engineering notes that do not fit a single folder.", .kind = .collection, .indexable = false },
};

const project_entries = blk: {
    @setEvalBranchQuota(30_000);
    // Core keeps its original V1 canonical route, /core.
    var result: [projects.all.len - 1]Metadata = undefined;
    var i: usize = 0;
    for (projects.all) |project| {
        if (std.mem.eql(u8, project.slug, "core")) continue;
        result[i] = .{
            .path = std.fmt.comptimePrint("/projects/{s}", .{project.slug}),
            .title = if (std.mem.eql(u8, project.slug, "web-framework")) "KokoW — Native Zig Web Framework | Koko" else if (std.mem.eql(u8, project.slug, "storage")) "KokoB — Embedded Versioned Storage Engine | Koko" else if (std.mem.eql(u8, project.slug, "idl")) "Koko IDL — WebIDL Compiler & Zig Bindings | Koko" else if (std.mem.eql(u8, project.slug, "v8")) "Koko V8 — Native V8 Build & Zig Bindings | Koko" else std.fmt.comptimePrint("{s} — {s} | Koko", .{ project.name, project.role }),
            .description = if (std.mem.eql(u8, project.slug, "web-framework")) "Define once. Run native. Explore KokoW routing, compile-time API contracts, native server-side rendering, embedded assets, SEO and the Koko Web V2 application." else if (std.mem.eql(u8, project.slug, "storage")) "Explore KokoB, an embedded Zig versioned storage engine for arbitrary data with content addressing, deduplication, immutable revisions, snapshots and restoration." else if (std.mem.eql(u8, project.slug, "idl")) "Explore Koko IDL, a runtime-neutral WebIDL compiler in Zig with source-backed parsing, semantic validation, canonical IR, native contract generation and host adapter boundaries." else if (std.mem.eql(u8, project.slug, "v8")) "Explore Koko V8, the experimental native V8 build, C++ bridge, opaque C ABI and Zig bindings for static integration with Koko Core." else project.description,
            .kind = .project,
            .repository = project.repository,
        };
        i += 1;
    }
    if (i != result.len) @compileError("unexpected Core alias registry size");
    break :blk result;
};

pub const entries = page_entries ++ project_entries;

pub const not_found: Metadata = .{
    .path = "",
    .title = "Page not found | Koko",
    .description = "The requested Koko page could not be found.",
    .kind = .not_found,
    .indexable = false,
};

pub fn lookup(path: []const u8) ?Metadata {
    for (entries) |entry| {
        if (std.mem.eql(u8, entry.path, path)) return entry;
    }
    return null;
}

pub fn canIndex(meta: Metadata, production: bool) bool {
    return production and meta.indexable and meta.kind != .not_found;
}

pub fn registry() !w.web.seo.Registry {
    return w.web.seo.Registry.init(config, &entries);
}

test "SEO metadata paths and titles are unique and article dates are sourced" {
    for (entries, 0..) |entry, i| {
        try std.testing.expect(entry.path.len > 0 and entry.path[0] == '/');
        try std.testing.expect(entry.path.len == 1 or entry.path[entry.path.len - 1] != '/');
        try std.testing.expect(entry.title.len > 0 and entry.description.len > 0);
        try std.testing.expect(lookup(entry.path) != null);
        try std.testing.expect(!canIndex(entry, false));
        for (entries[0..i]) |other| {
            try std.testing.expect(!std.mem.eql(u8, other.path, entry.path));
            try std.testing.expect(!std.mem.eql(u8, other.title, entry.title));
        }
        if (entry.kind == .article) {
            try std.testing.expect(entry.published_at != null and entry.author != null);
        }
    }
    try std.testing.expect(lookup("/missing") == null);
    try std.testing.expect(lookup("/projects/core") == null);
    try std.testing.expect(lookup("/core") != null);
    try std.testing.expect(!canIndex(not_found, true));
    try std.testing.expect(!canIndex(lookup("/blog/category/research").?, true));
}
