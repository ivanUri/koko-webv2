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
    .{ .slug = "kokow", .label = "KokoW", .description = "Routing, contracts, rendering, lifecycle and storage in the native KokoW web framework." },
    .{ .slug = "bug-stories", .label = "Bug Stories", .description = "Post-mortems and fixes — what broke, what we assumed, and what actually worked." },
    .{ .slug = "captcha-detection", .label = "Captcha & Detection", .description = "Bot detection, Google Search, trust tiers, and real-world gatekeeping." },
    .{ .slug = "fingerprint", .label = "Fingerprint", .description = "Canvas, WebGL, navigator, TLS, CreepJS parity, and antidetect signals." },
    .{ .slug = "performance", .label = "Performance", .description = "Benchmarks, crawl throughput, memory density, and measurement harnesses." },
    .{ .slug = "sdk", .label = "SDK", .description = "TypeScript SDK workflows, smoke tests, and agent-oriented APIs." },
    .{ .slug = "browser-engine", .label = "Browser Engine", .description = "DOM, CSS, layout, iframes, navigation, and engine-level behavior." },
    .{ .slug = "automation", .label = "Automation", .description = "CDP, input, scrolling, screenshots, and AI-driven automation." },
    .{ .slug = "research", .label = "Research", .description = "Papers, experiments, and notes from other browser projects." },
    .{ .slug = "dev-story", .label = "Dev Story", .description = "General engineering notes that do not fit a single folder." },
};

pub const Post = struct {
    slug: []const u8,
    title: []const u8,
    description: []const u8,
    /// ISO 8601 calendar date, YYYY-MM-DD.
    date: []const u8,
    minutes: u16,
    topic: []const u8,
};

pub const all = [_]Post{
    .{ .slug = "what-is-kokow-native-zig-web-framework", .title = "What Is KokoW? A Native Zig Web Framework", .description = "Learn what KokoW is, how its native Zig architecture separates routing, contracts, lifecycle and integrations, and where it fits.", .date = "2026-12-25", .minutes = 8, .topic = "kokow" },
    .{ .slug = "kokow-explicit-http-routing", .title = "How KokoW Makes HTTP Routing Explicit", .description = "Learn how KokoW validates routes, resolves precedence, handles methods and keeps HTTP routing explicit as applications grow.", .date = "2026-12-25", .minutes = 10, .topic = "kokow" },
    .{ .slug = "contract-first-apis-with-kokow", .title = "Contract-First APIs with KokoW and Koko IDL", .description = "How KokoW and Koko IDL separate service contracts, HTTP mapping and generated clients without coupling the runtime to a frontend.", .date = "2026-12-25", .minutes = 10, .topic = "kokow" },
    .{ .slug = "native-web-assets-and-server-rendering", .title = "Native Web Assets and Server-Rendered HTML with KokoW", .description = "Explore server-rendered HTML, explicit asset manifests and technical SEO in a native KokoW web application.", .date = "2026-12-25", .minutes = 9, .topic = "kokow" },
    .{ .slug = "lifecycle-and-resource-ownership-in-zig", .title = "Lifecycle and Resource Ownership in a Native Zig Server", .description = "Why KokoW treats startup, ownership, shutdown and resource lifetimes as first-class parts of a native web architecture.", .date = "2026-12-25", .minutes = 10, .topic = "kokow" },
    .{ .slug = "kokow-database-integrations", .title = "Database Integrations with KokoW: Keep Storage Replaceable", .description = "How KokoW provides a vendor-neutral database boundary for pools, transactions and migrations while keeping storage replaceable.", .date = "2026-12-25", .minutes = 10, .topic = "kokow" },
};

pub fn topicIndex(slug: []const u8) ?usize {
    for (topics, 0..) |topic, i| {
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
