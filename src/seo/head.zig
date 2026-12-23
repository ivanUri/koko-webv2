const std = @import("std");
const metadata = @import("metadata.zig");

const Buffer = struct {
    allocator: std.mem.Allocator,
    bytes: std.ArrayList(u8) = .empty,

    fn append(self: *Buffer, value: []const u8) !void {
        try self.bytes.appendSlice(self.allocator, value);
    }

    fn html(self: *Buffer, value: []const u8) !void {
        var start: usize = 0;
        for (value, 0..) |byte, i| {
            const escaped: ?[]const u8 = switch (byte) {
                '&' => "&amp;",
                '<' => "&lt;",
                '>' => "&gt;",
                '"' => "&quot;",
                '\'' => "&#39;",
                else => null,
            };
            if (escaped) |replacement| {
                try self.append(value[start..i]);
                try self.append(replacement);
                start = i + 1;
            }
        }
        try self.append(value[start..]);
    }

    fn tag(self: *Buffer, attr: []const u8, key: []const u8, value: []const u8) !void {
        try self.append("<meta ");
        try self.append(attr);
        try self.append("=\"");
        try self.html(key);
        try self.append("\" content=\"");
        try self.html(value);
        try self.append("\">\n");
    }

    fn named(self: *Buffer, key: []const u8, value: []const u8) !void {
        try self.tag("name", key, value);
    }

    fn property(self: *Buffer, key: []const u8, value: []const u8) !void {
        try self.tag("property", key, value);
    }

    /// JSON uses its own escaping rules, not HTML entities. Neutralize the
    /// characters with HTML raw-text significance after JSON serialization.
    fn json(self: *Buffer, value: anytype) !void {
        const serialized = try std.json.Stringify.valueAlloc(self.allocator, value, .{
            .emit_null_optional_fields = false,
        });
        defer self.allocator.free(serialized);
        try self.append("<script type=\"application/ld+json\">");
        var start: usize = 0;
        for (serialized, 0..) |byte, i| {
            const escaped: ?[]const u8 = switch (byte) {
                '<' => "\\u003c",
                '>' => "\\u003e",
                '&' => "\\u0026",
                else => null,
            };
            if (escaped) |replacement| {
                try self.append(serialized[start..i]);
                try self.append(replacement);
                start = i + 1;
            }
        }
        try self.append(serialized[start..]);
        try self.append("</script>\n");
    }
};

const Publisher = struct {
    @"@type": []const u8 = "Organization",
    name: []const u8 = "Koko",
    url: []const u8 = metadata.origin ++ "/",
};
const Byline = struct {
    @"@type": []const u8 = "Person",
    name: []const u8,
};
const PageId = struct {
    @"@type": []const u8 = "WebPage",
    @"@id": []const u8,
};
const Schema = struct {
    @"@context": []const u8 = "https://schema.org",
    @"@type": []const u8,
    url: []const u8,
    name: []const u8,
    description: []const u8,
    inLanguage: []const u8 = "en",
    publisher: Publisher = .{},
    image: []const u8 = metadata.image_url,
    headline: ?[]const u8 = null,
    mainEntityOfPage: ?PageId = null,
    datePublished: ?[]const u8 = null,
    dateModified: ?[]const u8 = null,
    author: ?Byline = null,
    articleSection: ?[]const u8 = null,
    codeRepository: ?[]const u8 = null,
};

fn structuredData(out: *Buffer, meta: metadata.Metadata, url: []const u8) !void {
    const article = meta.kind == .article or meta.kind == .documentation;
    const schema_type: []const u8 = switch (meta.kind) {
        .website => if (std.mem.eql(u8, meta.path, "/")) "WebSite" else "WebPage",
        .collection => "CollectionPage",
        .article => "BlogPosting",
        .documentation => "TechArticle",
        .project => "SoftwareSourceCode",
        .not_found => return,
    };
    try out.json(Schema{
        .@"@type" = schema_type,
        .url = url,
        .name = if (std.mem.eql(u8, meta.path, "/")) "Koko" else meta.title,
        .description = meta.description,
        .headline = if (article) meta.title else null,
        .mainEntityOfPage = if (article) .{ .@"@id" = url } else null,
        .datePublished = meta.published_at,
        .dateModified = meta.modified_at,
        .author = if (meta.author) |name| .{ .name = name } else null,
        .articleSection = meta.section,
        .codeRepository = meta.repository,
    });
}

const Crumb = struct {
    @"@type": []const u8 = "ListItem",
    position: usize,
    name: []const u8,
    item: []const u8,
};

/// Only real navigation parents are included; /projects has no public page.
fn breadcrumbs(out: *Buffer, meta: metadata.Metadata, url: []const u8) !void {
    if (std.mem.eql(u8, meta.path, "/")) return;
    var items: [3]Crumb = undefined;
    items[0] = .{ .position = 1, .name = "Koko", .item = metadata.origin ++ "/" };
    var len: usize = 1;
    const parent: ?Crumb = if (std.mem.startsWith(u8, meta.path, "/docs/"))
        .{ .position = 2, .name = "Documentation", .item = metadata.origin ++ "/docs" }
    else if (std.mem.startsWith(u8, meta.path, "/blog/"))
        .{ .position = 2, .name = "Engineering Blog", .item = metadata.origin ++ "/blog" }
    else if (meta.kind == .project)
        .{ .position = 2, .name = "Ecosystem", .item = metadata.origin ++ "/ecosystem" }
    else
        null;
    if (parent) |crumb| {
        items[len] = crumb;
        len += 1;
    }
    items[len] = .{ .position = len + 1, .name = meta.title, .item = url };
    len += 1;
    try out.json(.{
        .@"@context" = "https://schema.org",
        .@"@type" = "BreadcrumbList",
        .itemListElement = items[0..len],
    });
}

/// Caller owns the returned HTML. This function emits only SEO head content;
/// the common layout owns charset, CSS, icons and script assets.
pub fn render(allocator: std.mem.Allocator, meta: metadata.Metadata, production: bool) ![]const u8 {
    var out: Buffer = .{ .allocator = allocator };
    errdefer out.bytes.deinit(allocator);

    const indexable = metadata.canIndex(meta, production);
    try out.append("<title>");
    try out.html(meta.title);
    try out.append("</title>\n");
    try out.named("description", meta.description);
    try out.named("robots", if (indexable) "index, follow" else "noindex, nofollow");

    // A missing page must not canonicalize to the home page or expose its
    // request URL in social metadata. Its status is set by the HTTP layer.
    if (meta.kind != .not_found) {
        const url = try std.fmt.allocPrint(allocator, "{s}{s}", .{ metadata.origin, meta.path });
        defer allocator.free(url);
        try out.append("<link rel=\"canonical\" href=\"");
        try out.html(url);
        try out.append("\">\n");

        try out.property("og:type", if (meta.kind == .article) "article" else "website");
        try out.property("og:site_name", "Koko");
        try out.property("og:locale", "en_US");
        try out.property("og:title", meta.title);
        try out.property("og:description", meta.description);
        try out.property("og:url", url);
        try out.property("og:image", metadata.image_url);
        try out.property("og:image:width", "1200");
        try out.property("og:image:height", "630");
        try out.property("og:image:alt", "Koko — Native infrastructure for the web");

        if (meta.kind == .article) {
            if (meta.published_at) |date| try out.property("article:published_time", date);
            if (meta.modified_at) |date| try out.property("article:modified_time", date);
            if (meta.section) |section| try out.property("article:section", section);
            if (meta.author) |author| try out.named("author", author);
        }

        try out.named("twitter:card", "summary_large_image");
        try out.named("twitter:title", meta.title);
        try out.named("twitter:description", meta.description);
        try out.named("twitter:image", metadata.image_url);
        try out.named("twitter:image:alt", "Koko — Native infrastructure for the web");

        // JSON-LD is non-executable data; there is no inline executable JS nor
        // change to the response's existing restrictive CSP.
        try structuredData(&out, meta, url);
        try breadcrumbs(&out, meta, url);
    }

    return try out.bytes.toOwnedSlice(allocator);
}

test "head safely escapes HTML and raw-text JSON-LD independently" {
    const allocator = std.testing.allocator;
    const meta: metadata.Metadata = .{
        .path = "/test",
        .title = "Unsafe & \"quoted\" </title><script>",
        .description = "</script><script>alert(1)</script>",
        .kind = .article,
        .published_at = "2026-06-30T04:37:58.201Z",
    };
    const html = try render(allocator, meta, true);
    defer allocator.free(html);
    try std.testing.expect(std.mem.indexOf(u8, html, "Unsafe &amp; &quot;quoted&quot; &lt;/title&gt;") != null);
    try std.testing.expect(std.mem.indexOf(u8, html, "\\u003c/script\\u003e") != null);
    try std.testing.expect(std.mem.indexOf(u8, html, "</script><script>") == null);
    try std.testing.expect(std.mem.indexOf(u8, html, "content=\"index, follow\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, html, "datePublished") != null);

    const start_tag = "<script type=\"application/ld+json\">";
    const start = std.mem.indexOf(u8, html, start_tag).? + start_tag.len;
    const end = start + std.mem.indexOf(u8, html[start..], "</script>").?;
    const parsed = try std.json.parseFromSlice(std.json.Value, allocator, html[start..end], .{});
    defer parsed.deinit();
    try std.testing.expectEqualStrings(meta.description, parsed.value.object.get("description").?.string);
    try std.testing.expect(parsed.value.object.get("dateModified") == null);
}

test "preview and 404 are nonindexable" {
    const allocator = std.testing.allocator;
    const preview = try render(allocator, metadata.lookup("/").?, false);
    defer allocator.free(preview);
    try std.testing.expect(std.mem.indexOf(u8, preview, "noindex, nofollow") != null);
    try std.testing.expect(std.mem.indexOf(u8, preview, "https://kokoio.com/") != null);
    const missing = try render(allocator, metadata.not_found, true);
    defer allocator.free(missing);
    try std.testing.expect(std.mem.indexOf(u8, missing, "noindex, nofollow") != null);
    try std.testing.expect(std.mem.indexOf(u8, missing, "canonical") == null);
    try std.testing.expect(std.mem.indexOf(u8, missing, "application/ld+json") == null);
}
