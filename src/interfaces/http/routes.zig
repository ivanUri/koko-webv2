const std = @import("std");
const w = @import("kokow");
const catalog = @import("../../application/catalog.zig");
const pages = @import("../../presentation/pages.zig");
const legacy = @import("../../presentation/legacy_pages.zig");
const blog = @import("../../presentation/blog.zig");
const docs = @import("../../presentation/docs.zig");
const benchmarks = @import("../../presentation/benchmark_index.zig");
const assets = @import("assets.zig");

const metadata = @import("../../seo/metadata.zig");
const seo = @import("../../seo/runtime.zig");

const security_headers = [_]w.Header{
    .{ .name = "content-security-policy", .value = "default-src 'none'; style-src 'self'; script-src 'self' https://static.cloudflareinsights.com; connect-src 'self' https://cloudflareinsights.com; font-src 'self'; img-src 'self' data:; base-uri 'none'; frame-ancestors 'none'; form-action 'none'" },
    .{ .name = "x-content-type-options", .value = "nosniff" },
    .{ .name = "referrer-policy", .value = "no-referrer" },
};
const discovery_headers = security_headers ++ [_]w.Header{
    .{ .name = "link", .value = "</.well-known/ard.json>; rel=\"ard\"; type=\"application/ai-catalog+json\"" },
};
const nonindex_headers = security_headers ++ [_]w.Header{
    .{ .name = "x-robots-tag", .value = "noindex, nofollow" },
};

/// Pages prerendered at startup. Set once before serving; while null, every
/// request is rendered live.
pub var store: ?*const w.web.assets.Store = null;

/// Embedded files and crawler resources are neither indexed pages nor hidden.
fn isResource(path: []const u8) bool {
    for (assets.files) |file| {
        if (std.mem.eql(u8, file.path, path)) return true;
    }
    for ([_][]const u8{ "/sitemap.xml", "/feed.xml", "/llms.txt", "/robots.txt", "/.well-known/ard.json", "/.well-known/ai-catalog.json" }) |resource| {
        if (std.mem.eql(u8, resource, path)) return true;
    }
    return false;
}

fn headersFor(path: []const u8, status: w.Status) []const w.Header {
    const code = @backingInt(status);
    if (!seo.isProduction() or code >= 400 or code == 302) return &nonindex_headers;
    if (isResource(path)) return &security_headers;
    // A permanent redirect points at a canonical page.
    if (code == 308) return &discovery_headers;
    const meta = metadata.lookup(path) orelse return &nonindex_headers;
    return if (meta.indexable) &discovery_headers else &nonindex_headers;
}

fn hasHeader(headers: []const w.Header, name: []const u8) bool {
    for (headers) |header| {
        if (std.ascii.eqlIgnoreCase(header.name, name)) return true;
    }
    return false;
}

fn secure(ctx: *w.Context, response: w.Response) !w.Response {
    const extra = headersFor(ctx.request.path, response.status);
    const merged = try ctx.allocator.alloc(w.Header, response.headers.len + extra.len);
    @memcpy(merged[0..response.headers.len], response.headers);
    var count = response.headers.len;
    for (extra) |header| {
        if (hasHeader(response.headers, header.name)) continue;
        merged[count] = header;
        count += 1;
    }
    var result = response;
    result.headers = merged[0..count];
    return result;
}

fn respond(ctx: *w.Context, next: w.Next) anyerror!w.Response {
    if (store) |ready| {
        // Query-bearing pages must reach their handler. The blog uses the
        // query string for pagination, while the canonical page remains
        // safely served from the prerendered asset store.
        const is_blog_pagination = ctx.request.query.len != 0 and
            (std.mem.eql(u8, ctx.request.path, "/blog") or
                std.mem.startsWith(u8, ctx.request.path, "/blog/category/"));
        if (!is_blog_pagination and ready.contains(ctx.request.path))
            return secure(ctx, try ready.respond(ctx.allocator, ctx.request));
    }
    return secure(ctx, try next.run(ctx));
}

pub const middleware = [_]w.Middleware{respond};

fn pageNotFound(ctx: *w.Context) !w.Response {
    const seo_head = try seo.headFor(ctx.allocator, metadata.not_found);
    const html = try pages.legacy(ctx.allocator, seo_head, "<h1>Page not found</h1><p><a href=\"/\">Return home</a></p>");
    return w.Response.html(html).withStatus(.not_found);
}

fn home(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup("/") orelse unreachable;
    return w.Response.html(try pages.index(ctx.allocator, true, try seo.headFor(ctx.allocator, meta)));
}
fn ecosystem(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup("/ecosystem") orelse unreachable;
    return w.Response.html(try pages.index(ctx.allocator, false, try seo.headFor(ctx.allocator, meta)));
}
fn architecture(ctx: *w.Context) !w.Response {
    const meta = metadata.lookup("/architecture") orelse unreachable;
    return w.Response.html(try pages.architecture(ctx.allocator, try seo.headFor(ctx.allocator, meta)));
}
const core_redirect_headers = [_]w.Header{.{ .name = "location", .value = "/core" }};
fn coreRedirect(ctx: *w.Context) !w.Response {
    _ = ctx;
    return .{ .status = @fromBackingInt(@intCast(308)), .headers = &core_redirect_headers };
}

fn project(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return pageNotFound(ctx);
    if (std.mem.eql(u8, slug, "core")) return coreRedirect(ctx);
    const item = catalog.find(slug) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return w.Response.html(try pages.detail(ctx.allocator, item, try seo.headFor(ctx.allocator, meta)));
}
fn health(ctx: *w.Context) !w.Response {
    return w.Response.json(ctx.allocator, .{ .status = "ok" });
}
fn projects(ctx: *w.Context) !w.Response {
    return w.Response.json(ctx.allocator, catalog.all);
}
fn migrated(ctx: *w.Context) !w.Response {
    const page = legacy.find(ctx.request.path) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return w.Response.html(try pages.legacy(ctx.allocator, try seo.headFor(ctx.allocator, meta), page.body));
}
fn benchmarkPage(ctx: *w.Context) !w.Response {
    const page = benchmarks.find(ctx.request.path) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return w.Response.html(try pages.legacy(ctx.allocator, try seo.headFor(ctx.allocator, meta), page.body));
}
fn documentation(ctx: *w.Context) !w.Response {
    const page = legacy.find(ctx.request.path) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return w.Response.html(try docs.render(ctx.allocator, page.path, page.body, try seo.headFor(ctx.allocator, meta)));
}
fn projectDocumentation(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return pageNotFound(ctx);
    const item = catalog.find(slug) orelse return pageNotFound(ctx);
    if (docs.projectOwner(slug) == null) {
        // No internal guide collection yet. Only trusted registry URLs may
        // become redirect destinations; the request never controls the host.
        const headers = try ctx.allocator.alloc(w.Header, 1);
        headers[0] = .{ .name = "location", .value = item.repository };
        return .{ .status = @fromBackingInt(@intCast(302)), .headers = headers };
    }
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    return w.Response.html(try docs.render(ctx.allocator, meta.path, "", try seo.headFor(ctx.allocator, meta)));
}
fn blogDetail(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return pageNotFound(ctx);
    const page = legacy.find(ctx.request.path) orelse return pageNotFound(ctx);
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    const html = try blog.renderDetail(ctx.allocator, slug, page.body, try seo.headFor(ctx.allocator, meta)) orelse return pageNotFound(ctx);
    return w.Response.html(html);
}
fn blogIndex(ctx: *w.Context) !w.Response {
    const page = if (ctx.query("page")) |raw| blk: {
        const value = std.fmt.parseInt(usize, raw, 10) catch return pageNotFound(ctx);
        break :blk if (value == 0) return pageNotFound(ctx) else value;
    } else 1;
    const meta = metadata.lookup(ctx.request.path) orelse return pageNotFound(ctx);
    const html = try blog.render(ctx.allocator, ctx.param("slug"), page, try seo.headFor(ctx.allocator, meta)) orelse return pageNotFound(ctx);
    return w.Response.html(html);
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
            return .{ .status = @fromBackingInt(@intCast(308)), .headers = headers };
        }
    }
    return pageNotFound(ctx);
}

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
    .{ .method = .GET, .pattern = "/benchmarks", .handler = benchmarkPage },
    .{ .method = .GET, .pattern = "/benchmarks/:slug", .handler = benchmarkPage },
    .{ .method = .GET, .pattern = "/compatibility", .handler = migrated },
    .{ .method = .GET, .pattern = "/docs", .handler = documentation },
    .{ .method = .GET, .pattern = "/docs/:slug", .handler = documentation },
    .{ .method = .GET, .pattern = "/docs/projects/:slug", .handler = projectDocumentation },
    .{ .method = .GET, .pattern = "/blog", .handler = blogIndex },
    .{ .method = .GET, .pattern = "/blog/:slug", .handler = blogDetail },
    .{ .method = .GET, .pattern = "/blog/category/:slug", .handler = blogIndex },
    .{ .method = .GET, .pattern = "/feed.xml", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/sitemap.xml", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/llms.txt", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/.well-known/ard.json", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/.well-known/ai-catalog.json", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/icon.svg", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/icon-dark-32x32.png", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/icon-light-32x32.png", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/apple-icon.png", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/opengraph-image", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/assets/*path", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/fonts/*path", .handler = assets.handler },
    .{ .method = .GET, .pattern = "/health", .handler = health },
    .{ .method = .GET, .pattern = "/api/v1/projects", .handler = projects },
    .{ .method = .GET, .pattern = "/robots.txt", .handler = seo.resource },
    .{ .method = .GET, .pattern = "/*path", .handler = fallback },
};
