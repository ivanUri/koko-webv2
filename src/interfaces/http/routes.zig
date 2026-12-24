const std = @import("std");
const w = @import("kokow");
const catalog = @import("../../application/catalog.zig");
const pages = @import("../../presentation/pages.zig");
const legacy = @import("../../presentation/legacy_pages.zig");
const blog = @import("../../presentation/blog.zig");
const docs = @import("../../presentation/docs.zig");

const metadata = @import("../../seo/metadata.zig");
const seo = @import("../../seo/runtime.zig");

const security_headers = [_]w.Header{
    .{ .name = "content-security-policy", .value = "default-src 'none'; style-src 'self'; script-src 'self'; connect-src 'self'; font-src 'self'; img-src 'self' data:; base-uri 'none'; frame-ancestors 'none'; form-action 'none'" },
    .{ .name = "x-content-type-options", .value = "nosniff" },
    .{ .name = "referrer-policy", .value = "no-referrer" },
};
const discovery_headers = security_headers ++ [_]w.Header{
    .{ .name = "link", .value = "</.well-known/ard.json>; rel=\"ard\"; type=\"application/ai-catalog+json\"" },
};
const nonindex_headers = security_headers ++ [_]w.Header{
    .{ .name = "x-robots-tag", .value = "noindex, nofollow" },
};

fn secure(ctx: *w.Context, response: w.Response, indexable: bool) !w.Response {
    var result = response;
    const headers: []const w.Header = if (seo.isProduction() and indexable) &discovery_headers else &nonindex_headers;
    if (response.headers.len == 0) {
        result.headers = headers;
    } else {
        const merged = try ctx.allocator.alloc(w.Header, response.headers.len + headers.len);
        @memcpy(merged[0..response.headers.len], response.headers);
        @memcpy(merged[response.headers.len..], headers);
        result.headers = merged;
    }
    return result;
}

fn pageNotFound(ctx: *w.Context) !w.Response {
    const seo_head = try seo.headFor(ctx.allocator, metadata.not_found);
    const html = try pages.legacy(ctx.allocator, seo_head, "<h1>Page not found</h1><p><a href=\"/\">Return home</a></p>");
    return secure(ctx, w.Response.html(html).withStatus(.not_found), false);
}

fn home(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup("/") orelse unreachable;
    return secure(ctx, w.Response.html(try pages.index(ctx.allocator, true, try seo.headFor(ctx.allocator, meta))), meta.indexable);
}
fn ecosystem(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup("/ecosystem") orelse unreachable;
    return secure(ctx, w.Response.html(try pages.index(ctx.allocator, false, try seo.headFor(ctx.allocator, meta))), meta.indexable);
}
fn architecture(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup("/architecture") orelse unreachable;
    return secure(ctx, try pages.architectureStreaming(ctx, try seo.headFor(ctx.allocator, meta)), meta.indexable);
}
const core_redirect_headers = [_]w.Header{.{ .name = "location", .value = "/core" }};
fn coreRedirect(ctx: *w.Context) !w.Response {
    return secure(ctx, .{ .status = @enumFromInt(308), .headers = &core_redirect_headers }, true);
}

fn project(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return pageNotFound(ctx);
    if (std.mem.eql(u8, slug, "core")) return coreRedirect(ctx);
    const item = catalog.find(slug) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return secure(ctx, w.Response.html(try pages.detail(ctx.allocator, item, try seo.headFor(ctx.allocator, meta))), meta.indexable);
}
fn health(ctx: *w.Context) !w.Response {
    return secure(ctx, try w.Response.json(ctx.allocator, .{ .status = "ok" }), false);
}
fn projects(ctx: *w.Context) !w.Response {
    return secure(ctx, try w.Response.json(ctx.allocator, catalog.all), false);
}
fn migrated(ctx: *w.Context) !w.Response {
    const page = legacy.find(ctx.request.path) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return secure(ctx, w.Response.html(try pages.legacy(ctx.allocator, try seo.headFor(ctx.allocator, meta), page.body)), meta.indexable);
}
fn documentation(ctx: *w.Context) !w.Response {
    const page = legacy.find(ctx.request.path) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return secure(ctx, w.Response.html(try docs.render(ctx.allocator, page.path, page.body, try seo.headFor(ctx.allocator, meta))), meta.indexable);
}
fn projectDocumentation(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return pageNotFound(ctx);
    const item = catalog.find(slug) orelse return pageNotFound(ctx);
    if (docs.projectOwner(slug) == null) {
        // No internal guide collection yet. Only trusted registry URLs may
        // become redirect destinations; the request never controls the host.
        const headers = try ctx.allocator.alloc(w.Header, 1);
        headers[0] = .{ .name = "location", .value = item.repository };
        return secure(ctx, .{ .status = @enumFromInt(302), .headers = headers }, false);
    }
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return secure(ctx, w.Response.html(try docs.render(ctx.allocator, meta.path, "", try seo.headFor(ctx.allocator, meta))), meta.indexable);
}
fn blogIndex(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    const html = try blog.render(ctx.allocator, ctx.param("slug"), try seo.headFor(ctx.allocator, meta)) orelse return pageNotFound(ctx);
    return secure(ctx, w.Response.html(html), meta.indexable);
}
// Only known canonical HTML routes are redirected. Unknown URLs keep a
// genuine 404 and no request-provided host is used in Location.
fn fallback(ctx: *w.Context) !w.Response {
    const path = ctx.request.path;
    if (std.mem.eql(u8, path, "/projects/core/")) return coreRedirect(ctx);
    if (path.len > 1 and path[path.len - 1] == '/') {
        if (metadata.lookup(path[0 .. path.len - 1])) |entry| {
            const headers = try ctx.allocator.alloc(w.Header, 1);
            headers[0] = .{ .name = "location", .value = entry.path };
            return secure(ctx, .{ .status = @enumFromInt(308), .headers = headers }, entry.indexable);
        }
    }
    return pageNotFound(ctx);
}

const assets = [_]w.web.assets.File{
    .{ .path = "/icon.svg", .content_type = "image/svg+xml", .bytes = @embedFile("icon_svg"), .cache = .revalidate },
    .{ .path = "/icon-dark-32x32.png", .content_type = "image/png", .bytes = @embedFile("icon_dark"), .cache = .revalidate },
    .{ .path = "/icon-light-32x32.png", .content_type = "image/png", .bytes = @embedFile("icon_light"), .cache = .revalidate },
    .{ .path = "/apple-icon.png", .content_type = "image/png", .bytes = @embedFile("apple_icon"), .cache = .revalidate },
    .{ .path = "/opengraph-image", .content_type = "image/png", .bytes = @embedFile("og_image"), .cache = .revalidate },
    .{ .path = "/fonts/InterVariable.woff2", .content_type = "font/woff2", .bytes = @embedFile("font_sans"), .cache = .revalidate },
    .{ .path = "/fonts/JetBrainsMono-Regular.woff2", .content_type = "font/woff2", .bytes = @embedFile("font_mono_legacy"), .cache = .revalidate },
    .{ .path = "/fonts/JetBrainsMono-Variable.woff2", .content_type = "font/woff2", .bytes = @embedFile("font_mono"), .cache = .revalidate },
    .{ .path = "/fonts/GeistPixel-Line.woff2", .content_type = "font/woff2", .bytes = @embedFile("font_pixel"), .cache = .revalidate },
    .{ .path = "/assets/site.js", .content_type = "text/javascript; charset=utf-8", .bytes = @embedFile("site_js"), .cache = .revalidate },
    .{ .path = "/assets/site.css", .content_type = "text/css; charset=utf-8", .bytes = @embedFile("site_css"), .cache = .revalidate },
};
// The complete asset allowlist needs more comptime validation than the default quota.
const asset_handler = blk: {
    @setEvalBranchQuota(100_000);
    break :blk w.web.assets.handler(&assets);
};

pub const all = [_]w.Route{
    .{ .method = .GET, .pattern = "/", .handler = home },
    .{ .method = .GET, .pattern = "/ecosystem", .handler = ecosystem },
    .{ .method = .GET, .pattern = "/architecture", .handler = architecture },
    .{ .method = .GET, .pattern = "/projects/:slug", .handler = project },
    .{ .method = .GET, .pattern = "/core", .handler = migrated },
    .{ .method = .GET, .pattern = "/sdk", .handler = migrated },
    .{ .method = .GET, .pattern = "/observatory", .handler = migrated },
    .{ .method = .GET, .pattern = "/features", .handler = migrated },
    .{ .method = .GET, .pattern = "/how-it-works", .handler = migrated },
    .{ .method = .GET, .pattern = "/use-cases", .handler = migrated },
    .{ .method = .GET, .pattern = "/compare", .handler = migrated },
    .{ .method = .GET, .pattern = "/changelog", .handler = migrated },
    .{ .method = .GET, .pattern = "/status", .handler = migrated },
    .{ .method = .GET, .pattern = "/security", .handler = migrated },
    .{ .method = .GET, .pattern = "/license", .handler = migrated },
    .{ .method = .GET, .pattern = "/roadmap", .handler = migrated },
    .{ .method = .GET, .pattern = "/benchmarks", .handler = migrated },
    .{ .method = .GET, .pattern = "/compatibility", .handler = migrated },
    .{ .method = .GET, .pattern = "/docs", .handler = documentation },
    .{ .method = .GET, .pattern = "/docs/:slug", .handler = documentation },
    .{ .method = .GET, .pattern = "/docs/projects/:slug", .handler = projectDocumentation },
    .{ .method = .GET, .pattern = "/blog", .handler = blogIndex },
    .{ .method = .GET, .pattern = "/blog/:slug", .handler = migrated },
    .{ .method = .GET, .pattern = "/blog/category/:slug", .handler = blogIndex },
    .{ .method = .GET, .pattern = "/feed.xml", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/sitemap.xml", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/llms.txt", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/.well-known/ard.json", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/.well-known/ai-catalog.json", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/icon.svg", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/icon-dark-32x32.png", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/icon-light-32x32.png", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/apple-icon.png", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/opengraph-image", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/fonts/InterVariable.woff2", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/fonts/JetBrainsMono-Regular.woff2", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/fonts/JetBrainsMono-Variable.woff2", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/fonts/GeistPixel-Line.woff2", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/health", .handler = health },
    .{ .method = .GET, .pattern = "/api/v1/projects", .handler = projects },
    .{ .method = .GET, .pattern = "/assets/site.js", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/assets/site.css", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/robots.txt", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/*path", .handler = fallback },
};
