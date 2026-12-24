//! Renders every page once at startup. Content is fixed for the life of the
//! process, so requests are then served from precomputed bytes with ETags and
//! gzip. Stylesheet, script and font URLs carry a content version, which lets
//! browsers cache them as immutable.
const std = @import("std");
const w = @import("kokow");
const assets = @import("assets.zig");
const metadata = @import("../../seo/metadata.zig");

const resources = [_][]const u8{ "/sitemap.xml", "/feed.xml", "/llms.txt", "/robots.txt", "/.well-known/ard.json", "/.well-known/ai-catalog.json" };

const Pin = struct { path: []const u8, version: [16]u8 };

/// `app` must render live, that is, without a store installed yet.
pub fn build(gpa: std.mem.Allocator, app: w.App) !w.web.assets.Store {
    var arena = std.heap.ArenaAllocator.init(gpa);
    defer arena.deinit();
    const a = arena.allocator();
    var files: std.ArrayList(w.web.assets.File) = .empty;
    var pins: std.ArrayList(Pin) = .empty;

    // Fonts come first because the stylesheet's own version depends on theirs.
    for (assets.files) |file| {
        if (!std.mem.startsWith(u8, file.path, "/fonts/")) continue;
        try pins.append(a, .{ .path = file.path, .version = w.web.assets.version(file.bytes) });
    }
    const font_count = pins.items.len;
    for (assets.files) |file| {
        var copy = file;
        if (std.mem.eql(u8, file.path, "/assets/site.css")) copy.bytes = try pin(a, file.bytes, pins.items[0..font_count], '\'');
        if (std.mem.startsWith(u8, file.path, "/assets/")) try pins.append(a, .{ .path = file.path, .version = w.web.assets.version(copy.bytes) });
        try files.append(a, copy);
    }

    for (metadata.entries) |entry| try files.append(a, try render(a, app, entry.path, pins.items));
    for (resources) |path| try files.append(a, try render(a, app, path, pins.items));
    return w.web.assets.Store.init(gpa, files.items);
}

fn render(a: std.mem.Allocator, app: w.App, path: []const u8, pins: []const Pin) !w.web.assets.File {
    const response = app.handle(a, try w.http.Request.init(.GET, path, &.{}, ""));
    if (response.status != .ok or response.stream != null or response.body.len == 0) return error.PrerenderFailed;
    const is_html = std.mem.startsWith(u8, response.content_type, "text/html");
    return .{
        .path = path,
        .content_type = response.content_type,
        .bytes = if (is_html) try pin(a, response.body, pins, '"') else response.body,
        .cache = .revalidate,
    };
}

/// Appends the version to each URL that appears whole between two `quote`s, so
/// prose that merely mentions a path is left alone.
fn pin(a: std.mem.Allocator, input: []const u8, pins: []const Pin, quote: u8) ![]const u8 {
    var output = input;
    for (pins) |item| {
        const needle = try std.fmt.allocPrint(a, "{c}{s}{c}", .{ quote, item.path, quote });
        const replacement = try std.fmt.allocPrint(a, "{c}{s}?v={s}{c}", .{ quote, item.path, &item.version, quote });
        output = try std.mem.replaceOwned(u8, a, output, needle, replacement);
    }
    return output;
}

test "only whole quoted URLs receive a version" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const pins = [_]Pin{.{ .path = "/assets/a.js", .version = "0123456789abcdef".* }};
    const out = try pin(arena.allocator(), "<script src=\"/assets/a.js\"></script> see /assets/a.js", &pins, '"');
    try std.testing.expectEqualStrings("<script src=\"/assets/a.js?v=0123456789abcdef\"></script> see /assets/a.js", out);
}
