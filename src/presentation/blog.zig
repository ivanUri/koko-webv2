const std = @import("std");
const w = @import("kokow");
const legacy = @import("legacy_pages.zig");

pub const Topic = struct {
    slug: []const u8,
    label: []const u8,
    description: []const u8,
};

pub const topics = [_]Topic{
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

const Post = struct {
    href: w.SafeUrl,
    title: []const u8,
    date: []const u8,
    datetime: []const u8,
    category: []const u8,
    category_href: w.SafeUrl,
    reading_time: []const u8,
    topic_index: usize,
};

fn post(comptime path: []const u8, comptime topic_index: usize, comptime day: []const u8, comptime minutes: []const u8) Post {
    @setEvalBranchQuota(30_000);
    const page = legacy.find(path) orelse @compileError("Blog post route is missing: " ++ path);
    const topic = topics[topic_index];
    return .{
        .href = w.SafeUrl.initComptime(path),
        .title = page.title,
        .date = "Dec " ++ day ++ ", 2026",
        .datetime = "2026-12-" ++ day,
        .category = topic.label,
        .category_href = w.SafeUrl.initComptime("/blog/category/" ++ topic.slug),
        .reading_time = minutes ++ " min read",
        .topic_index = topic_index,
    };
}

const published_posts = [_]Post{
    post("/blog/what-is-kokow-native-zig-web-framework", 8, "25", "8"),
    post("/blog/kokow-explicit-http-routing", 5, "25", "10"),
    post("/blog/contract-first-apis-with-kokow", 4, "25", "10"),
    post("/blog/native-web-assets-and-server-rendering", 3, "25", "9"),
    post("/blog/lifecycle-and-resource-ownership-in-zig", 8, "25", "10"),
    post("/blog/kokow-database-integrations", 0, "25", "10"),
};

const TopicView = struct {
    label: []const u8,
    href: w.SafeUrl,
    current: []const u8,
};

const TopicLink = struct {
    label: []const u8,
    href: w.SafeUrl,
};

const all_posts_href = w.SafeUrl.initComptime("/blog");

const topic_links = blk: {
    @setEvalBranchQuota(30_000);
    var links: [topics.len]TopicLink = undefined;
    for (topics, 0..) |topic, i| {
        links[i] = .{
            .label = topic.label,
            .href = w.SafeUrl.initComptime("/blog/category/" ++ topic.slug),
        };
    }
    break :blk links;
};

const Model = struct {
    seo_head: w.TrustedHtml,
    description: []const u8,
    heading: []const u8,
    count: []const u8,
    topics: []const TopicView,
    posts: []const Post,
    empty: bool,
};

const BlogPage = w.web.template.Layout(@embedFile("templates/layout.html"), @embedFile("templates/blog.html"), Model);

pub fn render(allocator: std.mem.Allocator, slug: ?[]const u8, seo_head: w.TrustedHtml) !?[]const u8 {
    var selected: ?usize = null;
    if (slug) |value| {
        for (topics, 0..) |topic, i| {
            if (std.mem.eql(u8, topic.slug, value)) {
                selected = i;
                break;
            }
        }
        if (selected == null) return null;
    }

    var links: [topics.len + 1]TopicView = undefined;
    links[0] = .{
        .label = "All posts",
        .href = all_posts_href,
        .current = if (selected == null) "page" else "false",
    };
    for (topic_links, 0..) |link, i| {
        links[i + 1] = .{
            .label = link.label,
            .href = link.href,
            .current = if (selected != null and selected.? == i) "page" else "false",
        };
    }

    var filtered: [published_posts.len]Post = undefined;
    var count: usize = 0;
    for (published_posts) |article| {
        if (selected == null or article.topic_index == selected.?) {
            filtered[count] = article;
            count += 1;
        }
    }
    var count_buffer: [40]u8 = undefined;
    const count_label = try std.fmt.bufPrint(&count_buffer, "{d} {s}", .{ count, if (count == 1) "article" else "articles" });
    const model = Model{
        .seo_head = seo_head,
        .description = if (selected) |i| topics[i].description else "Published development stories and benchmark context.",
        .heading = if (selected) |i| topics[i].label else "All posts",
        .count = count_label,
        .topics = &links,
        .posts = filtered[0..count],
        .empty = count == 0,
    };
    return try BlogPage.renderAlloc(allocator, &model);
}
