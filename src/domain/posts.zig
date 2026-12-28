//! The journal registry. Publishing an article takes one entry here and its body
//! in src/presentation/content/blog--<slug>.html; routes, the blog index, page
//! metadata, the sitemap, the feed and llms.txt follow from this list.
const std = @import("std");

pub const Topic = struct {
    slug: []const u8,
    label: []const u8,
    description: []const u8,
};

pub const topics = [_]Topic{
    .{ .slug = "ecosystem", .label = "Koko Ecosystem", .description = "How Koko's execution, application, storage and contract projects fit together." },
    .{ .slug = "core", .label = "Koko Core", .description = "Browser execution, extraction and AI-agent workflows powered by Koko Core." },
    .{ .slug = "web-framework", .label = "KokoW", .description = "Native web applications and APIs built with the KokoW framework." },
    .{ .slug = "storage", .label = "KokoB", .description = "Versioned storage, durable data and application integrations with KokoB." },
    .{ .slug = "idl", .label = "Koko IDL", .description = "Typed contracts, WebIDL modeling and generated bindings across the Koko ecosystem." },
    .{ .slug = "tools", .label = "Koko Tools & Libraries", .description = "SDKs, protocols and supporting libraries that connect Koko projects together." },
};

/// V1 category URLs remain available as empty, noindex compatibility pages.
/// They are kept separate so the current blog navigation only exposes topics
/// that match the published Koko ecosystem articles.
pub const legacy_topics = [_]Topic{
    .{ .slug = "kokow", .label = "KokoW", .description = "Archived KokoW engineering notes." },
    .{ .slug = "bug-stories", .label = "Bug Stories", .description = "Archived post-mortems and fixes." },
    .{ .slug = "captcha-detection", .label = "Captcha & Detection", .description = "Archived notes on bot detection and trust tiers." },
    .{ .slug = "fingerprint", .label = "Fingerprint", .description = "Archived notes on browser fingerprint signals." },
    .{ .slug = "performance", .label = "Performance", .description = "Archived benchmark and measurement notes." },
    .{ .slug = "sdk", .label = "SDK", .description = "Archived SDK workflow notes." },
    .{ .slug = "browser-engine", .label = "Browser Engine", .description = "Archived browser engine notes." },
    .{ .slug = "automation", .label = "Automation", .description = "Archived automation notes." },
    .{ .slug = "research", .label = "Research", .description = "Archived research notes." },
    .{ .slug = "dev-story", .label = "Dev Story", .description = "Archived general engineering notes." },
};

pub const Post = struct {
    slug: []const u8,
    title: []const u8,
    description: []const u8,
    /// Editorial deck and optional topic-specific kicker for the article page.
    deck: []const u8,
    kicker: []const u8 = "",
    title_id: []const u8 = "article-title",
    /// ISO 8601 calendar date, YYYY-MM-DD.
    date: []const u8,
    minutes: u16,
    topic: []const u8,
};

/// Editorial selection for the all-posts landing page; never duplicated in the feed.
pub const featured_slug = "kokoio-platform-architecture";

pub const all = [_]Post{
    .{ .slug = "what-is-kokow-native-zig-web-framework", .title = "What Is KokoW? A Native Zig Web Framework", .description = "Learn what KokoW is, how its native Zig architecture separates routing, contracts, lifecycle and integrations, and where it fits.", .deck = "A durable overview of KokoW's architecture and the boundaries that make native HTTP applications easier to evolve.", .kicker = "", .title_id = "article-title", .date = "2026-12-25", .minutes = 8, .topic = "web-framework" },
    .{ .slug = "kokow-explicit-http-routing", .title = "How KokoW Makes HTTP Routing Explicit", .description = "Learn how KokoW validates routes, resolves precedence, handles methods and keeps HTTP routing explicit as applications grow.", .deck = "Why a visible, validated route table is a better foundation for HTTP applications that need to keep evolving.", .kicker = "", .title_id = "article-title", .date = "2026-12-25", .minutes = 10, .topic = "web-framework" },
    .{ .slug = "contract-first-apis-with-kokow", .title = "Contract-First APIs with KokoW and Koko IDL", .description = "How KokoW and Koko IDL separate service contracts, HTTP mapping and generated clients without coupling the runtime to a frontend.", .deck = "How KokoW separates service contracts from HTTP mapping so APIs can evolve without coupling the server to a frontend.", .kicker = "", .title_id = "article-title", .date = "2026-12-25", .minutes = 10, .topic = "idl" },
    .{ .slug = "native-web-assets-and-server-rendering", .title = "Native Web Assets and Server-Rendered HTML with KokoW", .description = "Explore server-rendered HTML, explicit asset manifests and technical SEO in a native KokoW web application.", .deck = "A practical look at serving HTML and public assets from a native application without requiring a frontend runtime in production.", .kicker = "", .title_id = "article-title", .date = "2026-12-25", .minutes = 9, .topic = "web-framework" },
    .{ .slug = "lifecycle-and-resource-ownership-in-zig", .title = "Lifecycle and Resource Ownership in a Native Zig Server", .description = "Why KokoW treats startup, ownership, shutdown and resource lifetimes as first-class parts of a native web architecture.", .deck = "Why startup, shutdown and ownership deserve the same design attention as request handling.", .kicker = "", .title_id = "article-title", .date = "2026-12-25", .minutes = 10, .topic = "web-framework" },
    .{ .slug = "kokow-database-integrations", .title = "Database Integrations with KokoW: Keep Storage Replaceable", .description = "How KokoW provides a vendor-neutral database boundary for pools, transactions and migrations while keeping storage replaceable.", .deck = "How a vendor-neutral database boundary lets applications choose storage without making the web framework own the database.", .kicker = "", .title_id = "article-title", .date = "2026-12-25", .minutes = 10, .topic = "storage" },
    .{ .slug = "kokoio-platform-architecture", .title = "The Koko Ecosystem: Architecture Around Stable Platform Boundaries", .description = "A practical guide to how Koko Core, KokoW, KokoB and Koko IDL divide responsibility, integrate through explicit boundaries and remain replaceable.", .deck = "How Koko Core, KokoW, KokoB and Koko IDL work together without forcing every application to depend on one implementation.", .kicker = "Koko ecosystem · Platform architecture", .title_id = "kokoio-architecture-title", .date = "2026-12-26", .minutes = 10, .topic = "ecosystem" },
    .{ .slug = "koko-core-stable-execution-boundary", .title = "Koko Core: Designing a Stable Browser Execution Boundary", .description = "A practical browser-runtime guide to sessions, navigation, extraction, capability status and failure ownership in Koko Core.", .deck = "How to run browser sessions, navigation and extraction without coupling application code to the engine underneath.", .kicker = "Koko Core · Browser runtime", .title_id = "core-boundary-title", .date = "2026-12-26", .minutes = 10, .topic = "core" },
    .{ .slug = "kokow-native-web-platform-boundaries", .title = "KokoW: Native Web Applications Without Framework Lock-In", .description = "A practical KokoW guide to explicit routing, server rendering, lifecycle ownership and replaceable native web integrations.", .deck = "A practical guide to explicit routing, server rendering, lifecycle ownership and replaceable integrations in a native Zig web application.", .kicker = "KokoW · Native web framework", .title_id = "kokow-boundaries-title", .date = "2026-12-26", .minutes = 10, .topic = "web-framework" },
    .{ .slug = "kokob-versioned-storage-platform-boundary", .title = "KokoB: Versioned Storage as a Durable Platform Boundary", .description = "A practical KokoB guide to logical objects, immutable revisions, snapshots, chunk reuse and recovery without storage-layout coupling.", .deck = "How content identity, immutable revisions, snapshots and recovery let an application preserve history without depending on storage layout.", .kicker = "KokoB · Versioned storage", .title_id = "kokob-boundary-title", .date = "2026-12-26", .minutes = 10, .topic = "storage" },
    .{ .slug = "koko-idl-contracts-without-runtime-coupling", .title = "Koko IDL: Contracts Without Coupling the Runtime to Code Generation", .description = "A practical Koko IDL guide to parsing, semantic validation, canonical IR, generated projections and runtime adapter boundaries.", .deck = "How a contract compiler can validate meaning, produce typed projections and keep generated code separate from runtime execution.", .kicker = "Koko IDL · Contract architecture", .title_id = "idl-contract-title", .date = "2026-12-26", .minutes = 10, .topic = "idl" },
    .{ .slug = "koko-core-session-isolation-lifecycle", .title = "Koko Core Sessions: Isolation, Ownership and Reliable Browser Lifecycles", .description = "Learn how Koko Core browser sessions isolate state, define resource ownership and make navigation, cancellation and cleanup predictable.", .deck = "A practical guide to treating browser sessions as explicit execution boundaries, from profile state to graceful teardown.", .kicker = "Koko Core - Sessions and lifecycle", .title_id = "core-sessions-title", .date = "2026-12-27", .minutes = 11, .topic = "core" },
    .{ .slug = "koko-core-agent-extraction-contracts", .title = "Koko Core Extraction APIs: Turning Dynamic Pages into Agent-Ready Evidence", .description = "How Koko Core extraction APIs use semantic results, bounded operations and evidence-aware workflows for reliable AI agent browsing.", .deck = "Why a useful browser result is more than HTML: it needs a defined extraction target, readiness condition, status and evidence.", .kicker = "Koko Core - Agent extraction", .title_id = "core-extraction-title", .date = "2026-12-27", .minutes = 11, .topic = "core" },
    .{ .slug = "koko-core-cdp-mcp-transport-boundaries", .title = "Koko Core, CDP and MCP: Choosing the Right Browser Automation Boundary", .description = "Understand how Koko Core, CDP and MCP fit together, what each layer owns and how to avoid coupling product logic to a transport protocol.", .deck = "A boundary-first explanation of browser transports, SDKs and agent tools around the Koko Core runtime.", .kicker = "Koko Core - Protocol boundaries", .title_id = "core-protocols-title", .date = "2026-12-27", .minutes = 10, .topic = "core" },
    .{ .slug = "koko-idl-semantic-validation", .title = "Koko IDL Semantic Validation: Why Parsing Is Not Enough for API Contracts", .description = "A deep guide to Koko IDL semantic validation, symbol resolution, type rules, source diagnostics and fail-fast contract compilation.", .deck = "How semantic validation turns valid-looking IDL text into a contract that generators and runtimes can safely consume.", .kicker = "Koko IDL - Semantic validation", .title_id = "idl-validation-title", .date = "2026-12-27", .minutes = 11, .topic = "idl" },
    .{ .slug = "koko-idl-generated-artifacts-versioning", .title = "Koko IDL Generated Artifacts: Reproducible Builds and Contract Versioning", .description = "Learn how to pin Koko IDL, review generated contracts, verify deterministic output and evolve APIs without hidden generator drift.", .deck = "A release-oriented guide to generated Zig, OpenAPI and TypeScript artifacts, from compiler pins to compatibility checks.", .kicker = "Koko IDL - Build and release", .title_id = "idl-artifacts-title", .date = "2026-12-27", .minutes = 11, .topic = "idl" },
};

pub fn topicIndex(slug: []const u8) ?usize {
    for (topics, 0..) |topic, i| {
        if (std.mem.eql(u8, topic.slug, slug)) return i;
    }
    return null;
}

pub fn legacyTopicIndex(slug: []const u8) ?usize {
    for (legacy_topics, 0..) |topic, i| {
        if (std.mem.eql(u8, topic.slug, slug)) return i;
    }
    return null;
}

pub fn countIn(slug: []const u8) usize {
    var count: usize = 0;
    for (all) |post| {
        if (std.mem.eql(u8, post.topic, slug)) count += 1;
    }
    return count;
}

test "every post has a unique slug, a known topic and a calendar date" {
    for (all, 0..) |post, i| {
        for (all[0..i]) |previous| try std.testing.expect(!std.mem.eql(u8, previous.slug, post.slug));
        try std.testing.expect(topicIndex(post.topic) != null);
        try std.testing.expectEqual(@as(usize, 10), post.date.len);
    }
}
