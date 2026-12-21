const w = @import("kokow");
const catalog = @import("../../application/catalog.zig");
const pages = @import("../../presentation/pages.zig");

fn secure(response: w.Response) w.Response {
    var result = response;
    result.headers = &.{
        .{ .name = "content-security-policy", .value = "default-src 'none'; style-src 'self'; img-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'none'" },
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
    return secure(w.Response.html(try pages.architecture(ctx.allocator)));
}
fn project(ctx: *w.Context) !w.Response {
    const slug = ctx.param("slug") orelse return w.Response.text("Not found").withStatus(.not_found);
    const item = catalog.find(slug) orelse return w.Response.text("Not found").withStatus(.not_found);
    return secure(w.Response.html(try pages.detail(ctx.allocator, item)));
}
fn core(ctx: *w.Context) !w.Response {
    return secure(w.Response.html(try pages.detail(ctx.allocator, catalog.find("core").?)));
}
fn sdk(ctx: *w.Context) !w.Response {
    return secure(w.Response.html(try pages.detail(ctx.allocator, catalog.find("sdk").?)));
}
fn observatory(ctx: *w.Context) !w.Response {
    return secure(w.Response.html(try pages.detail(ctx.allocator, catalog.find("observatory").?)));
}
fn health(ctx: *w.Context) !w.Response {
    return w.Response.json(ctx.allocator, .{ .status = "ok" });
}
fn projects(ctx: *w.Context) !w.Response {
    return w.Response.json(ctx.allocator, catalog.all);
}
fn robots(_: *w.Context) !w.Response {
    return w.Response.text("User-agent: *\nDisallow: /\n");
}
const assets = [_]w.web.assets.File{
    .{ .path = "/assets/site.css", .content_type = "text/css; charset=utf-8", .bytes = @embedFile("site_css"), .cache = .revalidate },
};
pub const all = [_]w.Route{
    .{ .method = .GET, .pattern = "/", .handler = home },
    .{ .method = .GET, .pattern = "/ecosystem", .handler = ecosystem },
    .{ .method = .GET, .pattern = "/architecture", .handler = architecture },
    .{ .method = .GET, .pattern = "/projects/:slug", .handler = project },
    .{ .method = .GET, .pattern = "/core", .handler = core },
    .{ .method = .GET, .pattern = "/sdk", .handler = sdk },
    .{ .method = .GET, .pattern = "/observatory", .handler = observatory },
    .{ .method = .GET, .pattern = "/health", .handler = health },
    .{ .method = .GET, .pattern = "/api/v1/projects", .handler = projects },
    .{ .method = .GET, .pattern = "/assets/site.css", .handler = w.web.assets.handler(&assets) },
    .{ .method = .GET, .pattern = "/robots.txt", .handler = robots },
};
