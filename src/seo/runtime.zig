const std = @import("std");
const w = @import("kokow");
const metadata = @import("metadata.zig");
const discovery = @import("discovery.zig");

const Runtime = struct {
    production: bool,
    heads: []const []const u8,
    missing_head: []const u8,
    files: [6]w.web.assets.File,
};

// The application owns this immutable release-time snapshot. Rendering stays
// in KokoW's transport-independent SEO module; this file only binds the
// application registry to static web resources and response handling.
var state: ?Runtime = null;

pub fn isProduction() bool {
    return if (state) |value| value.production else false;
}

fn filesFor(allocator: std.mem.Allocator, registry: w.web.seo.Registry, production: bool) ![6]w.web.assets.File {
    var files: [6]w.web.assets.File = undefined;
    var count: usize = 0;
    errdefer for (files[0..count]) |file| allocator.free(file.bytes);
    files[count] = .{ .path = "/sitemap.xml", .content_type = "application/xml; charset=utf-8", .bytes = try w.web.seo.sitemap(allocator, registry, production), .cache = .revalidate };
    count += 1;
    files[count] = .{ .path = "/feed.xml", .content_type = "application/rss+xml; charset=utf-8", .bytes = try w.web.seo.feed(allocator, registry), .cache = .revalidate };
    count += 1;
    files[count] = .{ .path = "/llms.txt", .content_type = "text/plain; charset=utf-8", .bytes = try discovery.llms(allocator, production), .cache = .revalidate };
    count += 1;
    files[count] = .{ .path = "/robots.txt", .content_type = "text/plain; charset=utf-8", .bytes = try w.web.seo.robots(allocator, registry, production), .cache = .revalidate };
    count += 1;
    const manifest: []const u8 = if (production) @embedFile("ard.json") else "{\"specVersion\":\"1.0\",\"entries\":[]}\n";
    files[count] = .{ .path = "/.well-known/ard.json", .content_type = "application/ai-catalog+json", .bytes = try allocator.dupe(u8, manifest), .cache = .revalidate };
    count += 1;
    files[count] = .{ .path = "/.well-known/ai-catalog.json", .content_type = "application/ai-catalog+json", .bytes = try allocator.dupe(u8, manifest), .cache = .revalidate };
    return files;
}

pub fn prepare(allocator: std.mem.Allocator, production: bool) !void {
    if (state != null) return error.SeoAlreadyInitialized;
    const registry = try metadata.registry();
    var heads = try allocator.alloc([]const u8, metadata.entries.len);
    var head_count: usize = 0;
    errdefer {
        for (heads[0..head_count]) |head| allocator.free(head);
        allocator.free(heads);
    }
    for (metadata.entries, 0..) |entry, i| {
        heads[i] = try w.web.seo.renderHead(allocator, registry, entry, production);
        head_count += 1;
    }
    const missing_head = try w.web.seo.renderHead(allocator, registry, metadata.not_found, production);
    errdefer allocator.free(missing_head);
    const files = try filesFor(allocator, registry, production);
    state = .{ .production = production, .heads = heads, .missing_head = missing_head, .files = files };
}

pub fn headFor(allocator: std.mem.Allocator, entry: metadata.Metadata) !w.TrustedHtml {
    if (state) |value| {
        if (entry.kind == .not_found) return w.web.template.trusted(value.missing_head);
        for (metadata.entries, 0..) |item, i| {
            if (std.mem.eql(u8, item.path, entry.path)) return w.web.template.trusted(value.heads[i]);
        }
    }
    const registry = try metadata.registry();
    return w.web.template.trusted(try w.web.seo.renderHead(allocator, registry, entry, isProduction()));
}

pub fn resource(ctx: *w.Context) !w.Response {
    var response: w.Response = if (state) |value| blk: {
        const bundle = try w.web.assets.Bundle.init(&value.files);
        break :blk try bundle.respond(ctx.allocator, ctx.request);
    } else blk: {
        const registry = try metadata.registry();
        const files = try filesFor(ctx.allocator, registry, false);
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
