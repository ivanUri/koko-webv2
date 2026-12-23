const std = @import("std");
const metadata = @import("metadata.zig");

const origin = metadata.origin;

const Buffer = struct {
    allocator: std.mem.Allocator,
    bytes: std.ArrayList(u8) = .empty,

    fn deinit(self: *Buffer) void {
        self.bytes.deinit(self.allocator);
    }

    fn add(self: *Buffer, text: []const u8) !void {
        try self.bytes.appendSlice(self.allocator, text);
    }

    fn take(self: *Buffer) ![]const u8 {
        return try self.bytes.toOwnedSlice(self.allocator);
    }

    fn xml(self: *Buffer, value: []const u8) !void {
        var start: usize = 0;
        for (value, 0..) |byte, i| {
            const escaped: ?[]const u8 = switch (byte) {
                '&' => "&amp;",
                '<' => "&lt;",
                '>' => "&gt;",
                '"' => "&quot;",
                '\'' => "&apos;",
                0...8, 11, 12, 14...31 => return error.InvalidXmlCharacter,
                else => null,
            };
            if (escaped) |replacement| {
                try self.add(value[start..i]);
                try self.add(replacement);
                start = i + 1;
            }
        }
        try self.add(value[start..]);
    }

    fn element(self: *Buffer, comptime name: []const u8, value: []const u8) !void {
        try self.add("<" ++ name ++ ">");
        try self.xml(value);
        try self.add("</" ++ name ++ ">");
    }

    fn urlElement(self: *Buffer, comptime name: []const u8, path: []const u8) !void {
        try self.add("<" ++ name ++ ">" ++ origin);
        try self.xml(path);
        try self.add("</" ++ name ++ ">");
    }

    fn markdownText(self: *Buffer, value: []const u8, comptime label: bool) !void {
        for (value) |byte| {
            switch (byte) {
                '\r', '\n', '\t' => try self.add(" "),
                '\\', '[', ']' => {
                    if (label) try self.add("\\");
                    try self.bytes.append(self.allocator, byte);
                },
                else => try self.bytes.append(self.allocator, byte),
            }
        }
    }

    fn markdownLink(self: *Buffer, entry: metadata.Metadata) !void {
        try self.add("- [");
        try self.markdownText(entry.title, true);
        try self.add("](" ++ origin);
        try self.add(entry.path);
        try self.add("): ");
        try self.markdownText(entry.description, false);
        try self.add("\n");
    }
};

const Day = struct { year: u32, month: u8, day: u8 };
const month_names = [_][]const u8{ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" };
const weekday_names = [_][]const u8{ "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" };

fn decimal(comptime T: type, value: []const u8) ?T {
    if (value.len == 0) return null;
    for (value) |byte| if (byte < '0' or byte > '9') return null;
    return std.fmt.parseInt(T, value, 10) catch null;
}

fn leap(year: u32) bool {
    return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0);
}

fn parseDay(value: []const u8) ?Day {
    if (value.len < 10 or value[4] != '-' or value[7] != '-') return null;
    const year = decimal(u32, value[0..4]) orelse return null;
    const month = decimal(u8, value[5..7]) orelse return null;
    const day = decimal(u8, value[8..10]) orelse return null;
    if (year == 0 or month == 0 or month > 12 or day == 0) return null;
    const days = [_]u8{ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
    const max_day = if (month == 2 and leap(year)) 29 else days[month - 1];
    if (day > max_day) return null;
    return .{ .year = year, .month = month, .day = day };
}

fn dayOfWeek(date: Day) usize {
    const offsets = [_]u32{ 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 };
    const year = if (date.month < 3) date.year - 1 else date.year;
    return @intCast((year + year / 4 - year / 100 + year / 400 + offsets[date.month - 1] + date.day) % 7);
}

// Accept only an explicit UTC timestamp. A calendar date alone is insufficient
// for an RSS publication time, and inventing a time or timezone is avoided.
fn rssDate(value: []const u8, buffer: []u8) ?[]const u8 {
    const date = parseDay(value) orelse return null;
    if (value.len < 20 or value[10] != 'T' or value[13] != ':' or value[16] != ':' or value[value.len - 1] != 'Z') return null;
    const hour = decimal(u8, value[11..13]) orelse return null;
    const minute = decimal(u8, value[14..16]) orelse return null;
    const second = decimal(u8, value[17..19]) orelse return null;
    if (hour > 23 or minute > 59 or second > 59) return null;
    if (value.len > 20) {
        if (value.len < 22 or value[19] != '.') return null;
        for (value[20 .. value.len - 1]) |byte| if (byte < '0' or byte > '9') return null;
    }
    return std.fmt.bufPrint(buffer, "{s}, {d:0>2} {s} {d:0>4} {d:0>2}:{d:0>2}:{d:0>2} +0000", .{
        weekday_names[dayOfWeek(date)], date.day, month_names[date.month - 1], date.year, hour, minute, second,
    }) catch null;
}

fn lastModified(entry: metadata.Metadata) ?[]const u8 {
    if (entry.modified_at) |date| if (parseDay(date) != null) return date[0..10];
    if (entry.published_at) |date| if (parseDay(date) != null) return date[0..10];
    return null;
}

fn publishedPost(entry: metadata.Metadata) bool {
    return entry.indexable and entry.kind == .article and entry.published_at != null;
}

// Discovery artifacts are generated exclusively from the same canonical page
// registry as the HTML head. No route is manually listed a second time.
pub fn sitemap(allocator: std.mem.Allocator, production: bool) ![]const u8 {
    var out: Buffer = .{ .allocator = allocator };
    defer out.deinit();
    try out.add("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n");
    if (production) {
        for (metadata.entries) |entry| {
            if (!entry.indexable) continue;
            try out.add("  <url>");
            try out.urlElement("loc", entry.path);
            if (lastModified(entry)) |date| try out.element("lastmod", date);
            try out.add("</url>\n");
        }
    }
    try out.add("</urlset>\n");
    return out.take();
}

pub fn robots(production: bool) []const u8 {
    const common =
        "User-agent: *\n" ++
        "Allow: /\n" ++
        "Disallow: /api/\n" ++
        "Disallow: /health\n";
    // Crawlers may read preview HTML to observe the noindex directive.
    // Private staging environments still require authentication.
    return if (production) common ++ "\nSitemap: " ++ origin ++ "/sitemap.xml\n" else common;
}

pub fn feed(allocator: std.mem.Allocator) ![]const u8 {
    var out: Buffer = .{ .allocator = allocator };
    defer out.deinit();
    try out.add("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" ++
        "<rss version=\"2.0\" xmlns:atom=\"http://www.w3.org/2005/Atom\">\n<channel>\n" ++
        "<title>Koko Engineering Notes</title>\n" ++
        "<link>" ++ origin ++ "/blog</link>\n" ++
        "<description>Published engineering notes</description>\n" ++
        "<language>en</language>\n" ++
        "<atom:link href=\"" ++ origin ++ "/feed.xml\" rel=\"self\" type=\"application/rss+xml\"/>\n");
    // Sort newest first by the verified UTC ISO timestamp, without maintaining
    // a second list of articles or duplicating their publication metadata.
    var articles: [metadata.entries.len]metadata.Metadata = undefined;
    var count: usize = 0;
    for (metadata.entries) |entry| {
        if (!publishedPost(entry)) continue;
        articles[count] = entry;
        count += 1;
    }
    // Stable insertion sort: the site has a small editorial registry.
    for (1..@max(count, 1)) |i| {
        const article = articles[i];
        var j = i;
        while (j > 0 and std.mem.order(u8, articles[j - 1].published_at.?, article.published_at.?) == .lt) : (j -= 1) {
            articles[j] = articles[j - 1];
        }
        articles[j] = article;
    }
    for (articles[0..count]) |entry| {
        try out.add("<item>\n");
        try out.element("title", entry.title);
        try out.urlElement("link", entry.path);
        try out.urlElement("guid", entry.path);
        try out.element("description", entry.description);
        var date_buffer: [64]u8 = undefined;
        if (rssDate(entry.published_at.?, &date_buffer)) |date| try out.element("pubDate", date);
        try out.add("\n</item>\n");
    }
    try out.add("</channel>\n</rss>\n");
    return out.take();
}

// Optional crawler discovery aid. This is not a search ranking signal or a
// replacement for normal crawlable HTML and sitemap.xml.
pub fn llms(allocator: std.mem.Allocator) ![]const u8 {
    var out: Buffer = .{ .allocator = allocator };
    defer out.deinit();
    try out.add("# Koko\n\n> Independent native web infrastructure.\n\n" ++
        "Benchmark and compatibility snapshots are historical, not claims about current releases.\n\n## Pages\n\n");
    for (metadata.entries) |entry| {
        if (!entry.indexable) continue;
        try out.markdownLink(entry);
    }
    try out.add("\n## Source\n\n- [GitHub repositories](https://github.com/ivanUri)\n");
    return out.take();
}

test "XML escaping and verified UTC RSS date" {
    var out: Buffer = .{ .allocator = std.testing.allocator };
    defer out.deinit();
    try out.xml("<&>\"' Tiếng Việt");
    try std.testing.expectEqualStrings("&lt;&amp;&gt;&quot;&apos; Tiếng Việt", out.bytes.items);

    var buffer: [64]u8 = undefined;
    try std.testing.expectEqualStrings("Tue, 30 Jun 2026 04:37:58 +0000", rssDate("2026-06-30T04:37:58.201Z", &buffer).?);
    try std.testing.expectEqualStrings("Thu, 29 Feb 2024 00:00:00 +0000", rssDate("2024-02-29T00:00:00Z", &buffer).?);
    try std.testing.expect(rssDate("2026-02-29T04:37:58Z", &buffer) == null);
    try std.testing.expect(rssDate("2026-06-30", &buffer) == null);
    try std.testing.expect(rssDate("2026-06-30T04:37:58+07:00", &buffer) == null);
}

test "sitemap, RSS and robots reflect canonical registry policy" {
    const prod = try sitemap(std.testing.allocator, true);
    defer std.testing.allocator.free(prod);
    const preview = try sitemap(std.testing.allocator, false);
    defer std.testing.allocator.free(preview);
    const rss = try feed(std.testing.allocator);
    defer std.testing.allocator.free(rss);
    const discovery = try llms(std.testing.allocator);
    defer std.testing.allocator.free(discovery);

    var expected_indexable: usize = 0;
    var expected_posts: usize = 0;
    for (metadata.entries) |entry| {
        if (entry.indexable) expected_indexable += 1;
        if (publishedPost(entry)) expected_posts += 1;
    }
    try std.testing.expectEqual(expected_indexable, std.mem.count(u8, prod, "<loc>"));
    try std.testing.expectEqual(@as(usize, 0), std.mem.count(u8, preview, "<loc>"));
    try std.testing.expectEqual(expected_posts, std.mem.count(u8, rss, "<item>"));
    // The historical feed and v1 content registry agree on this timestamp.
    try std.testing.expect(std.mem.indexOf(u8, rss, "<pubDate>Tue, 30 Jun 2026 04:37:58 +0000</pubDate>") != null);
    for (metadata.entries) |entry| {
        const loc = try std.fmt.allocPrint(std.testing.allocator, "<loc>{s}{s}</loc>", .{ origin, entry.path });
        defer std.testing.allocator.free(loc);
        try std.testing.expectEqual(entry.indexable, std.mem.indexOf(u8, prod, loc) != null);
    }
    try std.testing.expect(std.mem.indexOf(u8, discovery, origin ++ "/ecosystem") != null);
    try std.testing.expect(std.mem.indexOf(u8, robots(true), "Sitemap: " ++ origin ++ "/sitemap.xml") != null);
    try std.testing.expect(std.mem.indexOf(u8, robots(false), "Sitemap:") == null);
    try std.testing.expect(std.mem.indexOf(u8, robots(false), "Disallow: /\n") == null);
}
