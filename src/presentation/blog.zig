const std = @import("std");
const w = @import("kokow");
const journal = @import("../domain/posts.zig");

pub const topics = journal.topics;
pub const page_size: usize = 6;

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

const months = [_][]const u8{ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" };

fn view(comptime entry: journal.Post) Post {
    const index = journal.topicIndex(entry.topic) orelse @compileError("Unknown blog topic: " ++ entry.topic);
    const month = std.fmt.parseInt(usize, entry.date[5..7], 10) catch @compileError("Invalid post date: " ++ entry.date);
    return .{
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
    break :blk views;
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

fn pageHref(allocator: std.mem.Allocator, slug: ?[]const u8, page: usize) !w.SafeUrl {
    const base = if (slug) |value|
        try std.fmt.allocPrint(allocator, "/blog/category/{s}", .{value})
    else
        "/blog";
    if (page == 1) return try w.SafeUrl.init(base);
    return try w.SafeUrl.init(try std.fmt.allocPrint(allocator, "{s}?page={d}", .{ base, page }));
}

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
    page_label: []const u8,
    previous_href: w.SafeUrl,
    next_href: w.SafeUrl,
    has_previous: bool,
    has_next: bool,
    has_pagination: bool,
};

const BlogPage = w.web.template.Layout(@embedFile("templates/layout.html"), @embedFile("templates/blog.html"), Model);

pub fn render(allocator: std.mem.Allocator, slug: ?[]const u8, page: usize, seo_head: w.TrustedHtml) !?[]const u8 {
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
    var page_buffer: [40]u8 = undefined;
    const page_label = try std.fmt.bufPrint(&page_buffer, "Page {d} of {d}", .{ page, page_count });
    const legacy_topic = if (legacy_selected) |i| journal.legacy_topics[i] else null;
    const model = Model{
        .seo_head = seo_head,
        .description = if (selected) |i| topics[i].description else if (legacy_topic) |topic| topic.description else "Published engineering notes across the Koko ecosystem.",
        .heading = if (selected) |i| topics[i].label else if (legacy_topic) |topic| topic.label else "All posts",
        .count = count_label,
        .topics = &links,
        .posts = filtered[page_start..page_end],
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
