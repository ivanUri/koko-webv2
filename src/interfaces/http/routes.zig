const w = @import("kokow");
const catalog = @import("../../application/catalog.zig");
const pages = @import("../../presentation/pages.zig");
const legacy = @import("../../presentation/legacy_pages.zig");
const blog = @import("../../presentation/blog.zig");

fn secure(response: w.Response) w.Response {
    var result = response;
    result.headers = &.{
        .{ .name = "content-security-policy", .value = "default-src 'none'; style-src 'self'; script-src 'self'; font-src 'self'; img-src 'self' data:; base-uri 'none'; frame-ancestors 'none'; form-action 'none'" },
        .{ .name = "x-content-type-options", .value = "nosniff" },
        .{ .name = "referrer-policy", .value = "no-referrer" },
        .{ .name = "x-robots-tag", .value = "noindex, nofollow" },
    };
    return result;
}
fn home(ctx: *w.Context) !w.Response {
    return secure(w.Response.html(try pages.index(ctx.allocator, true)));
}
fn ecosystem(ctx: *w.Context) !w.Response {
    return secure(w.Response.html(try pages.index(ctx.allocator, false)));
}
fn architecture(ctx: *w.Context) !w.Response {
    return secure(try pages.architectureStreaming(ctx));
}
fn project(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return w.Response.text("Not found").withStatus(.not_found);
    const item = catalog.find(slug) orelse return w.Response.text("Not found").withStatus(.not_found);
    return secure(w.Response.html(try pages.detail(ctx.allocator, item)));
}
fn health(ctx: *w.Context) !w.Response {
    return w.Response.json(ctx.allocator, .{ .status = "ok" });
}
fn projects(ctx: *w.Context) !w.Response {
    return w.Response.json(ctx.allocator, catalog.all);
}
fn migrated(ctx: *w.Context) !w.Response {
    const page = legacy.find(ctx.request.path) orelse return secure(w.Response.html(try pages.legacy(ctx.allocator, "Not found", "<h1>Page not found</h1><p><a href=\"/\">Return home</a></p>"))).withStatus(.not_found);
    return secure(w.Response.html(try pages.legacy(ctx.allocator, page.title, page.body)));
}
fn blogIndex(ctx: *w.Context) !w.Response {
    const html = try blog.render(ctx.allocator, ctx.param("slug")) orelse return secure(w.Response.html(try pages.legacy(ctx.allocator, "Not found", "<h1>Page not found</h1><p><a href=\"/blog\">Return to engineering notes</a></p>"))).withStatus(.not_found);
    return secure(w.Response.html(html));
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
    .{ .path = "/feed.xml", .content_type = "application/rss+xml; charset=utf-8", .bytes = @embedFile("../../presentation/content/feed.xml"), .cache = .revalidate },
    .{ .path = "/sitemap.xml", .content_type = "application/xml; charset=utf-8", .bytes = @embedFile("../../presentation/content/sitemap.xml"), .cache = .revalidate },
    .{ .path = "/llms.txt", .content_type = "text/plain; charset=utf-8", .bytes = @embedFile("../../presentation/content/llms.txt"), .cache = .revalidate },
    .{ .path = "/robots.txt", .content_type = "text/plain; charset=utf-8", .bytes = "User-agent: *\nDisallow: /\n", .cache = .revalidate },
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
    .{ .method = .GET, .pattern = "/docs", .handler = migrated },
    .{ .method = .GET, .pattern = "/docs/:slug", .handler = migrated },
    .{ .method = .GET, .pattern = "/blog", .handler = blogIndex },
    .{ .method = .GET, .pattern = "/blog/:slug", .handler = migrated },
    .{ .method = .GET, .pattern = "/blog/category/:slug", .handler = blogIndex },
    .{ .method = .GET, .pattern = "/feed.xml", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/sitemap.xml", .handler = asset_handler },
    .{ .method = .GET, .pattern = "/llms.txt", .handler = asset_handler },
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
    .{ .method = .GET, .pattern = "/robots.txt", .handler = asset_handler },
};
