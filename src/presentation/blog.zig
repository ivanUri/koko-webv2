const std = @import("std");
const w = @import("kokow");
const journal = @import("../domain/posts.zig");

pub const topics = journal.topics;
pub const page_size: usize = 6;

const Post = struct {
    slug: []const u8,
    description: []const u8,
    href: w.SafeUrl,
    title: []const u8,
    date: []const u8,
    datetime: []const u8,
    category: []const u8,
    category_href: w.SafeUrl,
    reading_time: []const u8,
    topic_index: usize,
};

const months = [_][]const u8{ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" };

fn view(comptime entry: journal.Post) Post {
    const index = journal.topicIndex(entry.topic) orelse @compileError("Unknown blog topic: " ++ entry.topic);
    const month = std.fmt.parseInt(usize, entry.date[5..7], 10) catch @compileError("Invalid post date: " ++ entry.date);
    return .{
        .slug = entry.slug,
        .description = entry.description,
        .href = w.SafeUrl.initComptime("/blog/" ++ entry.slug),
        .title = entry.title,
        .date = months[month - 1] ++ " " ++ entry.date[8..10] ++ ", " ++ entry.date[0..4],
        .datetime = entry.date,
        .category = topics[index].label,
        .category_href = w.SafeUrl.initComptime("/blog/category/" ++ entry.topic),
        .reading_time = std.fmt.comptimePrint("{d} min read", .{entry.minutes}),
        .topic_index = index,
    };
}

const published_posts = blk: {
    @setEvalBranchQuota(100_000);
    var views: [journal.all.len]Post = undefined;
    for (journal.all, 0..) |entry, i| views[i] = view(entry);
    // Stable newest-first order; retain editorial registry order for equal dates.
    for (1..views.len) |i| {
        const item = views[i];
        var j = i;
        while (j > 0 and std.mem.order(u8, item.datetime, views[j - 1].datetime) == .gt) : (j -= 1) {
            views[j] = views[j - 1];
        }
        views[j] = item;
    }
    break :blk views;
};

const featured_post = blk: {
    for (published_posts) |post| {
        if (std.mem.eql(u8, post.slug, journal.featured_slug)) break :blk post;
    }
    @compileError("Featured article must reference a published post");
};

const TopicView = struct {
    count: []const u8,
    label: []const u8,
    href: w.SafeUrl,
    current: []const u8,
};

const TopicLink = struct {
    count: []const u8,
    label: []const u8,
    href: w.SafeUrl,
};

const all_posts_href = w.SafeUrl.initComptime("/blog");

fn pageHref(allocator: std.mem.Allocator, slug: ?[]const u8, page: usize) !w.SafeUrl {
    const base = if (slug) |value|
        try std.fmt.allocPrint(allocator, "/blog/category/{s}", .{value})
    else
        "/blog";
    if (page == 1) return try w.SafeUrl.init(base);
    return try w.SafeUrl.init(try std.fmt.allocPrint(allocator, "{s}?page={d}", .{ base, page }));
}

const topic_links = blk: {
    @setEvalBranchQuota(100_000);
    var links: [topics.len]TopicLink = undefined;
    for (topics, 0..) |topic, i| {
        links[i] = .{
            .count = std.fmt.comptimePrint("{d}", .{journal.countIn(topic.slug)}),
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
    featured: []const Post,
    posts: []const Post,
    empty: bool,
    page_label: []const u8,
    previous_href: w.SafeUrl,
    next_href: w.SafeUrl,
    has_previous: bool,
    has_next: bool,
    has_pagination: bool,
};

const BlogPage = w.web.template.Layout(@embedFile("templates/layout.html"), @embedFile("templates/blog.html"), Model);

pub fn render(allocator: std.mem.Allocator, slug: ?[]const u8, page: usize, seo_head: w.TrustedHtml) !?[]const u8 {
    if (page == 0) return null;
    var selected: ?usize = null;
    var legacy_selected: ?usize = null;
    if (slug) |value| {
        for (topics, 0..) |topic, i| {
            if (std.mem.eql(u8, topic.slug, value)) {
                selected = i;
                break;
            }
        }
        if (selected == null) legacy_selected = journal.legacyTopicIndex(value);
        if (selected == null and legacy_selected == null) return null;
    }

    var links: [topics.len + 1]TopicView = undefined;
    links[0] = .{
        .count = std.fmt.comptimePrint("{d}", .{journal.all.len}),
        .label = "All posts",
        .href = all_posts_href,
        .current = if (slug == null) "page" else "false",
    };
    for (topic_links, 0..) |link, i| {
        links[i + 1] = .{
            .count = link.count,
            .label = link.label,
            .href = link.href,
            .current = if (selected != null and selected.? == i) "page" else "false",
        };
    }

    var filtered: [published_posts.len]Post = undefined;
    var count: usize = 0;
    const all_posts = slug == null;
    if (all_posts) {
        filtered[0] = featured_post;
        count = 1;
    }
    for (published_posts) |article| {
        if (all_posts and std.mem.eql(u8, article.slug, journal.featured_slug)) continue;
        if ((selected == null and legacy_selected == null) or (selected != null and article.topic_index == selected.?)) {
            filtered[count] = article;
            count += 1;
        }
    }
    var count_buffer: [40]u8 = undefined;
    const count_label = try std.fmt.bufPrint(&count_buffer, "{d} {s}", .{ count, if (count == 1) "article" else "articles" });
    const page_count = if (count == 0) 1 else (count + page_size - 1) / page_size;
    if (page > page_count) return null;
    const page_start = (page - 1) * page_size;
    const page_end = @min(page_start + page_size, count);
    const show_featured = all_posts and page == 1;
    var page_buffer: [40]u8 = undefined;
    const page_label = try std.fmt.bufPrint(&page_buffer, "Page {d} of {d}", .{ page, page_count });
    const legacy_topic = if (legacy_selected) |i| journal.legacy_topics[i] else null;
    const model = Model{
        .seo_head = seo_head,
        .description = if (selected) |i| topics[i].description else if (legacy_topic) |topic| topic.description else "Technical articles across the Koko ecosystem, from runtime internals to native web infrastructure.",
        .heading = if (selected) |i| topics[i].label else if (legacy_topic) |topic| topic.label else "Latest articles",
        .count = count_label,
        .topics = &links,
        .featured = if (show_featured) filtered[0..1] else filtered[0..0],
        .posts = filtered[page_start + @as(usize, @intFromBool(show_featured)) .. page_end],
        .empty = count == 0,
        .page_label = page_label,
        .previous_href = if (page > 1) try pageHref(allocator, slug, page - 1) else all_posts_href,
        .next_href = if (page < page_count) try pageHref(allocator, slug, page + 1) else all_posts_href,
        .has_previous = page > 1,
        .has_next = page < page_count,
        .has_pagination = page_count > 1,
    };
    return try BlogPage.renderAlloc(allocator, &model);
}

const SectionLink = struct {
    href: w.SafeUrl,
    label: []const u8,
};

const DetailModel = struct {
    seo_head: w.TrustedHtml,
    article: Post,
    title_id: []const u8,
    kicker: []const u8,
    deck: []const u8,
    topics: []const TopicView,
    body: w.TrustedHtml,
    sections: []const SectionLink,
    has_sections: bool,
    related: []const Post,
};

const DetailPage = w.web.template.Layout(@embedFile("templates/layout.html"), @embedFile("templates/blog-detail.html"), DetailModel);

/// Article fragments use explicit, stable h2 IDs and plain-text headings.
fn sectionLinks(a: std.mem.Allocator, body: []const u8) ![]const SectionLink {
    var result: std.ArrayList(SectionLink) = .empty;
    var remaining = body;
    const prefix = "<h2 id=\"";
    while (std.mem.indexOf(u8, remaining, prefix)) |start| {
        remaining = remaining[start + prefix.len ..];
        const id_end = std.mem.indexOf(u8, remaining, "\">") orelse return error.InvalidArticleHeading;
        const id = remaining[0..id_end];
        remaining = remaining[id_end + 2 ..];
        const label_end = std.mem.indexOf(u8, remaining, "</h2>") orelse return error.InvalidArticleHeading;
        const label = remaining[0..label_end];
        if (id.len == 0 or label.len == 0) return error.InvalidArticleHeading;
        const href = try w.SafeUrl.init(try std.fmt.allocPrint(a, "#{s}", .{id}));
        try result.append(a, .{ .href = href, .label = label });
        remaining = remaining[label_end + "</h2>".len ..];
    }
    return result.items;
}

pub fn renderDetail(allocator: std.mem.Allocator, slug: []const u8, body: []const u8, seo_head: w.TrustedHtml) !?[]const u8 {
    var entry: ?journal.Post = null;
    for (journal.all) |post| {
        if (std.mem.eql(u8, post.slug, slug)) {
            entry = post;
            break;
        }
    }
    const source = entry orelse return null;
    const article = for (published_posts) |post| {
        if (std.mem.eql(u8, post.slug, slug)) break post;
    } else return null;
    var links: [topics.len + 1]TopicView = undefined;
    links[0] = .{ .count = "", .label = "All posts", .href = all_posts_href, .current = "false" };
    for (topic_links, 0..) |link, i| {
        links[i + 1] = .{
            .count = link.count,
            .label = link.label,
            .href = link.href,
            .current = if (article.topic_index == i) "true" else "false",
        };
    }
    // Prefer articles in the same topic, then fill with the newest other topics.
    var related: [2]Post = undefined;
    var count: usize = 0;
    for ([_]bool{ true, false }) |same_topic| {
        for (published_posts) |post| {
            if (count == related.len) break;
            if (std.mem.eql(u8, post.slug, slug)) continue;
            if ((post.topic_index == article.topic_index) != same_topic) continue;
            related[count] = post;
            count += 1;
        }
    }
    var scratch = std.heap.ArenaAllocator.init(allocator);
    defer scratch.deinit();
    const sections = try sectionLinks(scratch.allocator(), body);
    const model = DetailModel{
        .seo_head = seo_head,
        .article = article,
        .title_id = source.title_id,
        .kicker = if (source.kicker.len > 0) source.kicker else article.category,
        .deck = source.deck,
        .topics = &links,
        .body = w.web.template.trusted(body),
        .sections = sections,
        .has_sections = sections.len > 0,
        .related = related[0..count],
    };
    return try DetailPage.renderAlloc(allocator, &model);
}
