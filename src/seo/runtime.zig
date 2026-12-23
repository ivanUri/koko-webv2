const std = @import("std");
const w = @import("kokow");
const metadata = @import("metadata.zig");
const head = @import("head.zig");
const discovery = @import("discovery.zig");

const Runtime = struct {
    production: bool,
    heads: []const []const u8,
    missing_head: []const u8,
    files: [4]w.web.assets.File,
};

// Initialized once before the server accepts requests; immutable thereafter.
// Tests that dispatch directly through TestClient use the preview fallback.
var state: ?Runtime = null;

pub fn isProduction() bool {
    return if (state) |value| value.production else false;
}

fn filesFor(allocator: std.mem.Allocator, production: bool) ![4]w.web.assets.File {
    return .{
        .{ .path = "/sitemap.xml", .content_type = "application/xml; charset=utf-8", .bytes = try discovery.sitemap(allocator, production), .cache = .revalidate },
        .{ .path = "/feed.xml", .content_type = "application/rss+xml; charset=utf-8", .bytes = try discovery.feed(allocator), .cache = .revalidate },
        .{ .path = "/llms.txt", .content_type = "text/plain; charset=utf-8", .bytes = try discovery.llms(allocator), .cache = .revalidate },
        .{ .path = "/robots.txt", .content_type = "text/plain; charset=utf-8", .bytes = discovery.robots(production), .cache = .revalidate },
    };
}

pub fn prepare(allocator: std.mem.Allocator, production: bool) !void {
    if (state != null) return error.SeoAlreadyInitialized;
    const heads = try allocator.alloc([]const u8, metadata.entries.len);
    for (metadata.entries, 0..) |entry, i| {
        heads[i] = try head.render(allocator, entry, production);
    }
    state = .{
        .production = production,
        .heads = heads,
        .missing_head = try head.render(allocator, metadata.not_found, production),
        .files = try filesFor(allocator, production),
    };
}

pub fn headFor(allocator: std.mem.Allocator, entry: metadata.Metadata) !w.TrustedHtml {
    if (state) |*value| {
        if (entry.kind == .not_found) return w.web.template.trusted(value.missing_head);
        for (metadata.entries, 0..) |item, i| {
            if (std.mem.eql(u8, item.path, entry.path)) return w.web.template.trusted(value.heads[i]);
        }
    }
    return w.web.template.trusted(try head.render(allocator, entry, isProduction()));
}

pub fn resource(ctx: *w.Context) !w.Response {
    var response: w.Response = if (state) |*value| blk: {
        const bundle = try w.web.assets.Bundle.init(&value.files);
        break :blk try bundle.respond(ctx.allocator, ctx.request);
    } else blk: {
        const files = try filesFor(ctx.allocator, false);
        const bundle = try w.web.assets.Bundle.init(&files);
        break :blk try bundle.respond(ctx.allocator, ctx.request);
    };
    if (!isProduction()) {
        const headers = try ctx.allocator.alloc(w.Header, response.headers.len + 1);
        @memcpy(headers[0..response.headers.len], response.headers);
        headers[response.headers.len] = .{ .name = "x-robots-tag", .value = "noindex, nofollow" };
        response.headers = headers;
    }
    return response;
}
