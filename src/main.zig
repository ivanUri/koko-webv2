const std = @import("std");
const w = @import("kokow");
const routes = @import("interfaces/http/routes.zig");
const prerender = @import("interfaces/http/prerender.zig");
const posts = @import("domain/posts.zig");
const seo = @import("seo/runtime.zig");

var mode: []const u8 = "production";

fn announce(address: std.Io.net.IpAddress) void {
    std.log.info("Koko Web V2 ({s}) on http://127.0.0.1:{d}", .{ mode, address.getPort() });
}

const Command = struct { port: u16 = 8080, production: bool = true, auto_port: bool = false };

/// `[port] [--preview] [--auto-port]` in any order. The port is fixed unless
/// `--auto-port` is given, so a reverse proxy never loses the server.
fn parseArgs(args: []const []const u8) !Command {
    var command: Command = .{};
    var has_port = false;
    for (args) |arg| {
        if (std.mem.eql(u8, arg, "--preview")) {
            command.production = false;
        } else if (std.mem.eql(u8, arg, "--auto-port")) {
            command.auto_port = true;
        } else if (std.mem.eql(u8, arg, "--production")) {
            command.production = true; // Legacy invocation.
        } else {
            if (has_port) return error.InvalidArguments;
            command.port = std.fmt.parseInt(u16, arg, 10) catch return error.InvalidArguments;
            if (command.port == 0) return error.InvalidPort;
            has_port = true;
        }
    }
    return command;
}

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const command = try parseArgs(args[1..]);
    const production = command.production;
    try seo.prepare(init.arena.allocator(), production);
    const address = try std.Io.net.IpAddress.parse("127.0.0.1", command.port);
    const app = try w.App.init(&routes.all, &routes.middleware);
    var store = try prerender.build(init.gpa, app);
    defer store.deinit();
    routes.store = &store;
    var controller = w.server.ShutdownController.init(init.io);
    var signals = try w.runtime.signals.ProcessSignals.install(&controller);
    defer signals.deinit();
    mode = if (production) "production" else "preview";
    try w.server.serveWithShutdown(init.io, init.gpa, address, app, .{
        .request_timeout_ms = 5000,
        .write_timeout_ms = 5000,
        .shutdown_timeout_ms = 1000,
        .port_attempts = if (command.auto_port) 20 else 1,
        .on_listening = announce,
    }, &controller);
}

test "the port is fixed unless fallback is requested" {
    try std.testing.expectEqual(Command{}, try parseArgs(&.{}));
    try std.testing.expectEqual(Command{ .port = 3000, .production = false, .auto_port = true }, try parseArgs(&.{ "--auto-port", "3000", "--preview" }));
    try std.testing.expectError(error.InvalidPort, parseArgs(&.{"0"}));
    try std.testing.expectError(error.InvalidArguments, parseArgs(&.{ "3000", "3001" }));
    try std.testing.expectError(error.InvalidArguments, parseArgs(&.{"--prod"}));
}

test "native website routes" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    for ([_][]const u8{ "/", "/ecosystem", "/architecture", "/core", "/sdk", "/observatory", "/health", "/api/v1/projects", "/assets/site.css", "/assets/site.js", "/fonts/InterVariable.woff2", "/fonts/JetBrainsMono-Regular.woff2", "/fonts/JetBrainsMono-Variable.woff2", "/fonts/GeistPixel-Line.woff2", "/robots.txt", "/feed.xml", "/sitemap.xml", "/llms.txt", "/.well-known/ard.json", "/.well-known/ai-catalog.json" }) |path| {
        var response = try client.get(path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expect(response.body.len > 0);
    }
    var feed = try client.get("/feed.xml", &.{});
    defer feed.deinit();
    const etag = feed.header("etag") orelse return error.MissingStaticEtag;
    try std.testing.expectEqualStrings("application/rss+xml; charset=utf-8", feed.header("content-type") orelse "");
    var conditional = try client.get("/feed.xml", &.{.{ .name = "if-none-match", .value = etag }});
    defer conditional.deinit();
    try std.testing.expectEqual(w.Status.not_modified, conditional.status);
    var head = try client.head("/sitemap.xml", &.{});
    defer head.deinit();
    try std.testing.expectEqual(w.Status.ok, head.status);
    try std.testing.expectEqual(@as(usize, 0), head.body.len);
    var missing = try client.get("/projects/unknown", &.{});
    defer missing.deinit();
    try std.testing.expectEqual(w.Status.not_found, missing.status);
    var page = try client.get("/", &.{});
    defer page.deinit();
    try std.testing.expect(std.mem.indexOf(u8, page.body, "Native foundations for<br> the modern") != null);
    const csp = page.header("content-security-policy") orelse return error.MissingCsp;
    try std.testing.expect(std.mem.indexOf(u8, csp, "script-src 'self'") != null);
    try std.testing.expect(std.mem.indexOf(u8, csp, "https://static.cloudflareinsights.com") != null);
    try std.testing.expect(std.mem.indexOf(u8, csp, "https://cloudflareinsights.com") != null);
    try std.testing.expect(std.mem.indexOf(u8, csp, "font-src 'self'") != null);
    try std.testing.expect(std.mem.indexOf(u8, csp, "connect-src 'self'") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "/assets/site.js") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "mobile-menu") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "hero-wave") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "foundation-strip") == null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "foundations-title") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "flagship-list") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "KokoW · Route definition") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "component-directory") != null);
    try std.testing.expect(std.mem.indexOf(u8, page.body, "/blog/what-is-kokow-native-zig-web-framework") != null);
}

test "every migrated content route resolves and dynamic unknowns fail" {
    const legacy = @import("presentation/legacy_pages.zig");
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    for (legacy.all) |page| {
        var response = try client.get(page.path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expect(response.body.len > 0);
    }
    for ([_][]const u8{
        "/docs/unknown",
        "/blog/unknown",
        "/blog/category/unknown",
        "/blog/google-search-investigation-journey",
        "/blog/2026-06-29-microbench-baseline",
        "/blog/2026-06-30-sdk-smoke-and-workflows",
        "/blog/2026-06-29-google-search-nid-trust-tier",
        "/blog/owner-frame-cross-document-styles",
    }) |path| {
        var response = try client.get(path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.not_found, response.status);
    }
    for ([_][]const u8{ "/feed.xml", "/sitemap.xml", "/opengraph-image", "/icon.svg", "/apple-icon.png" }) |path| {
        var response = try client.get(path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expect(response.body.len > 0);
    }
}

test {
    _ = @import("domain/projects.zig");
    _ = @import("domain/posts.zig");
    _ = @import("interfaces/http/prerender.zig");
    _ = @import("seo/metadata.zig");
    _ = @import("seo/runtime.zig");
}

test "prerendered responses are compressed, versioned and protected" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    var store = try prerender.build(std.testing.allocator, app);
    defer store.deinit();
    routes.store = &store;
    defer routes.store = null;
    const client = w.TestClient.init(std.testing.allocator, app);

    var page = try client.get("/", &.{});
    defer page.deinit();
    const start = std.mem.indexOf(u8, page.body, "/assets/site.css?v=") orelse return error.MissingVersionedStylesheet;
    const url = page.body[start .. start + "/assets/site.css?v=".len + 16];
    try std.testing.expect(page.header("etag") != null);
    try std.testing.expect(page.header("content-security-policy") != null);

    var css = try client.get(url, &.{.{ .name = "accept-encoding", .value = "gzip" }});
    defer css.deinit();
    try std.testing.expectEqualStrings("gzip", css.header("content-encoding") orelse "");
    try std.testing.expectEqualStrings("public, max-age=31536000, immutable", css.header("cache-control") orelse "");
    try std.testing.expect(css.header("content-security-policy") != null);
    try std.testing.expect(css.header("referrer-policy") != null);

    var plain_css = try client.get("/assets/site.css", &.{});
    defer plain_css.deinit();
    try std.testing.expect(std.mem.indexOf(u8, plain_css.body, "/fonts/InterVariable.woff2?v=") != null);

    var cached = try client.get("/", &.{.{ .name = "if-none-match", .value = page.header("etag").? }});
    defer cached.deinit();
    try std.testing.expectEqual(w.Status.not_modified, cached.status);
    var head = try client.head("/sitemap.xml", &.{});
    defer head.deinit();
    try std.testing.expectEqual(w.Status.ok, head.status);
    try std.testing.expectEqual(@as(usize, 0), head.body.len);
    var missing = try client.get("/missing", &.{});
    defer missing.deinit();
    try std.testing.expectEqual(w.Status.not_found, missing.status);
}

test "ecosystem exposes every project in its designated group" {
    const catalog = @import("application/catalog.zig");
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    for ([_][]const u8{ "/", "/ecosystem" }) |url| {
        var response = try client.get(url, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        var offset: usize = 0;
        for (catalog.groups) |group| {
            const anchor = try std.fmt.allocPrint(std.testing.allocator, "id=\"{s}\"", .{group.id});
            defer std.testing.allocator.free(anchor);
            const pos = std.mem.indexOf(u8, response.body[offset..], anchor) orelse return error.MissingGroup;
            offset += pos + anchor.len;
        }
        for (catalog.all) |project| {
            const href = if (std.mem.eql(u8, project.slug, "core"))
                try std.testing.allocator.dupe(u8, "href=\"/core\"")
            else
                try std.fmt.allocPrint(std.testing.allocator, "href=\"/projects/{s}\"", .{project.slug});
            defer std.testing.allocator.free(href);
            try std.testing.expect(std.mem.indexOf(u8, response.body, href) != null);
        }
        if (std.mem.eql(u8, url, "/ecosystem")) {
            try std.testing.expect(std.mem.indexOf(u8, response.body, "class=\"registry-layout\"") != null);
            try std.testing.expectEqual(catalog.all.len, std.mem.count(u8, response.body, "class=\"registry-row\""));
            try std.testing.expectEqual(catalog.groups.len, std.mem.count(u8, response.body, "class=\"registry-group-name\""));
            try std.testing.expectEqual(catalog.groups.len + 1, std.mem.count(u8, response.body, "class=\"registry-count\""));
            try std.testing.expectEqual(catalog.all.len, std.mem.count(u8, response.body, "class=\"registry-project\""));
            try std.testing.expectEqual(catalog.all.len, std.mem.count(u8, response.body, "class=\"registry-role\""));
            var status_count: usize = 0;
            for (catalog.all) |project| {
                if (project.status != null) status_count += 1;
            }
            try std.testing.expectEqual(status_count, std.mem.count(u8, response.body, "class=\"registry-status\""));
            try std.testing.expect(std.mem.indexOf(u8, response.body, "flagship-item") == null);
            for (catalog.all) |project| {
                if (project.status) |status| try std.testing.expect(std.mem.indexOf(u8, response.body, status) != null);
            }
        } else {
            try std.testing.expect(std.mem.indexOf(u8, response.body, "flagship-item") != null);
        }
    }
    var api = try client.get("/api/v1/projects", &.{});
    defer api.deinit();
    const registry = try @import("seo/metadata.zig").registry();
    const map = try w.web.seo.sitemap(std.testing.allocator, registry, true);
    defer std.testing.allocator.free(map);
    try std.testing.expectEqual(w.Status.ok, api.status);
    for (catalog.all) |project| {
        const path = if (std.mem.eql(u8, project.slug, "core"))
            try std.testing.allocator.dupe(u8, "/core")
        else
            try std.fmt.allocPrint(std.testing.allocator, "/projects/{s}", .{project.slug});
        defer std.testing.allocator.free(path);
        var detail = try client.get(path, &.{});
        defer detail.deinit();
        try std.testing.expectEqual(w.Status.ok, detail.status);
        try std.testing.expect(std.mem.indexOf(u8, detail.body, project.name) != null);
        try std.testing.expect(std.mem.indexOf(u8, detail.body, project.repository) != null);
        try std.testing.expect(std.mem.indexOf(u8, api.body, project.slug) != null);
        try std.testing.expect(std.mem.indexOf(u8, map, path) != null);
        if (project.status) |status| try std.testing.expect(std.mem.indexOf(u8, detail.body, status) != null);
    }
}

test "journal index and every topic are rendered on the server" {
    const blog = @import("presentation/blog.zig");
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var index = try client.get("/blog", &.{});
    defer index.deinit();
    try std.testing.expectEqual(w.Status.ok, index.status);
    try std.testing.expectEqual(@min(posts.all.len, blog.page_size), std.mem.count(u8, index.body, "class=\"journal-post\""));
    try std.testing.expect(std.mem.indexOf(u8, index.body, std.fmt.comptimePrint("{d} articles", .{posts.all.len})) != null);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, index.body, "aria-current=\"page\""));
    try std.testing.expect(std.mem.indexOf(u8, index.body, "href=\"/feed.xml\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, index.body, "class=\"journal-pagination\"") != null);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, index.body, "data-featured=\"true\""));
    try std.testing.expectEqual(@min(posts.all.len, blog.page_size), std.mem.count(u8, index.body, "class=\"journal-excerpt\""));
    try std.testing.expectEqual(@as(usize, blog.topics.len + 1), std.mem.count(u8, index.body, "class=\"journal-topic-count\""));
    const featured_href = "/blog/" ++ posts.featured_slug;
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, index.body, "href=\"" ++ featured_href ++ "\""));
    var second = try client.get("/blog?page=2", &.{});
    defer second.deinit();
    try std.testing.expectEqual(w.Status.ok, second.status);
    try std.testing.expectEqual(@min(blog.page_size, posts.all.len - blog.page_size), std.mem.count(u8, second.body, "class=\"journal-post\""));
    try std.testing.expect(std.mem.indexOf(u8, second.body, "href=\"/blog\" rel=\"prev\"") != null);
    try std.testing.expectEqual(@as(usize, 0), std.mem.count(u8, second.body, "data-featured=\"true\""));
    var third = try client.get("/blog?page=3", &.{});
    defer third.deinit();
    try std.testing.expectEqual(w.Status.ok, third.status);
    try std.testing.expectEqual(posts.all.len - (blog.page_size * 2), std.mem.count(u8, third.body, "class=\"journal-post\""));
    try std.testing.expect(std.mem.indexOf(u8, third.body, "href=\"/blog?page=2\" rel=\"prev\"") != null);
    try std.testing.expectEqual(@as(usize, 0), std.mem.count(u8, third.body, "data-featured=\"true\""));
    for (posts.all) |post| {
        const link = try std.fmt.allocPrint(std.testing.allocator, "href=\"/blog/{s}\"", .{post.slug});
        defer std.testing.allocator.free(link);
        try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, index.body, link) + std.mem.count(u8, second.body, link) + std.mem.count(u8, third.body, link));
    }
    for (blog.topics) |topic| {
        const path = try std.fmt.allocPrint(std.testing.allocator, "/blog/category/{s}", .{topic.slug});
        defer std.testing.allocator.free(path);
        var response = try client.get(path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, response.body, "aria-current=\"page\""));
        const active = try std.fmt.allocPrint(std.testing.allocator, "href=\"{s}\" aria-current=\"page\"", .{path});
        defer std.testing.allocator.free(active);
        try std.testing.expect(std.mem.indexOf(u8, response.body, active) != null);
        const count = std.mem.count(u8, response.body, "class=\"journal-post\"");
        try std.testing.expectEqual(@min(posts.countIn(topic.slug), blog.page_size), count);
        try std.testing.expect(std.mem.indexOf(u8, response.body, "data-featured=\"true\"") == null);
        const empty = std.mem.indexOf(u8, response.body, "No published articles in this category.") != null;
        try std.testing.expectEqual(count == 0, empty);
    }
}

test "documentation hub and project scopes preserve every canonical article" {
    const registry = @import("presentation/docs_registry.zig");
    const catalog = @import("application/catalog.zig");
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var index = try client.get("/docs", &.{});
    defer index.deinit();
    try std.testing.expectEqual(w.Status.ok, index.status);
    try std.testing.expectEqual(catalog.all.len, std.mem.count(u8, index.body, "class=\"docs-row docs-project-row\""));
    try std.testing.expectEqual(@as(usize, 4), std.mem.count(u8, index.body, "class=\"docs-index-group\""));
    try std.testing.expectEqual(registry.entry_count, std.mem.count(u8, index.body, "class=\"docs-row docs-search-result\""));
    for (catalog.all) |item| {
        const path = try std.fmt.allocPrint(std.testing.allocator, "/docs/projects/{s}", .{item.slug});
        defer std.testing.allocator.free(path);
        var page = try client.get(path, &.{});
        defer page.deinit();
        if (std.mem.eql(u8, item.slug, "core") or std.mem.eql(u8, item.slug, "sdk")) {
            const project: registry.Owner = if (std.mem.eql(u8, item.slug, "core")) .core else .sdk;
            try std.testing.expectEqual(w.Status.ok, page.status);
            try std.testing.expectEqual(registry.ownerCount(project), std.mem.count(u8, page.body, "class=\"docs-nav-link\""));
            try std.testing.expectEqual(registry.ownerCount(project), std.mem.count(u8, page.body, "class=\"docs-row\""));
        } else {
            try std.testing.expectEqual(@as(w.Status, @fromBackingInt(@intCast(302))), page.status);
            try std.testing.expectEqualStrings(item.repository, page.header("location") orelse "");
        }
    }
    for (registry.groups) |group| {
        for (group.entries) |entry| {
            var page = try client.get(entry.path, &.{});
            defer page.deinit();
            try std.testing.expectEqual(w.Status.ok, page.status);
            try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, page.body, "<h1"));
            try std.testing.expect(std.mem.indexOf(u8, page.body, "class=\"docs-article blog-content\"") != null);
            try std.testing.expectEqual(registry.ownerCount(registry.owner(entry.path)), std.mem.count(u8, page.body, "class=\"docs-nav-link\""));
            try std.testing.expect(std.mem.indexOf(u8, page.body, "class=\"sidebar\"") == null);
            const other = if (registry.owner(entry.path) == .sdk) "/docs/mcp" else "/docs/sdk-quickstart";
            const unwanted = try std.fmt.allocPrint(std.testing.allocator, "class=\"docs-nav-link\" href=\"{s}\"", .{other});
            defer std.testing.allocator.free(unwanted);
            try std.testing.expect(std.mem.indexOf(u8, page.body, unwanted) == null);
        }
    }
    var missing = try client.get("/docs/projects/unknown", &.{});
    defer missing.deinit();
    try std.testing.expectEqual(w.Status.not_found, missing.status);
}

test "Core project detail is the canonical V1 route" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var page = try client.get("/core", &.{});
    defer page.deinit();
    try std.testing.expectEqual(w.Status.ok, page.status);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, page.body, "<h1"));
    try std.testing.expectEqual(@as(usize, 6), std.mem.count(u8, page.body, "class=\"core-feature\""));
    for ([_][]const u8{ "id=\"overview\"", "id=\"architecture\"", "id=\"capabilities\"", "id=\"benchmarks\"", "id=\"quick-start\"", "2026-06-29", "local static fixtures only", "https://github.com/ivanUri/koko-core" }) |fragment| {
        try std.testing.expect(std.mem.indexOf(u8, page.body, fragment) != null);
    }
    for ([_][]const u8{ "/projects/core", "/projects/core/" }) |path| {
        var alias = try client.get(path, &.{});
        defer alias.deinit();
        try std.testing.expectEqual(@as(w.Status, @fromBackingInt(@intCast(308))), alias.status);
        try std.testing.expectEqualStrings("/core", alias.header("location") orelse "");
    }
}

test "KokoW project detail renders native framework examples and evidence" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var page = try client.get("/projects/web-framework", &.{});
    defer page.deinit();
    try std.testing.expectEqual(w.Status.ok, page.status);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, page.body, "<h1"));
    try std.testing.expectEqual(@as(usize, 6), std.mem.count(u8, page.body, "class=\"kw-feature\""));
    for ([_][]const u8{ "Define once. Run native.", "id=\"architecture\"", "id=\"capabilities\"", "id=\"built-with\"", "id=\"quick-start\"", "/hello/:name", "200 OK", "zig build run -- 8080", "https://github.com/ivanUri/kokoW", "https://github.com/ivanUri/koko-webv2", "Illustrative response" }) |fragment| {
        try std.testing.expect(std.mem.indexOf(u8, page.body, fragment) != null);
    }
    try std.testing.expect(std.mem.indexOf(u8, page.body, "Development foundation") != null);
}

test "KokoB project detail renders storage architecture and qualified chunk reuse" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var page = try client.get("/projects/storage", &.{});
    defer page.deinit();
    try std.testing.expectEqual(w.Status.ok, page.status);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, page.body, "<h1"));
    try std.testing.expectEqual(@as(usize, 6), std.mem.count(u8, page.body, "class=\"kb-feature\""));
    try std.testing.expectEqual(@as(usize, 9), std.mem.count(u8, page.body, "class=\"kb-chunk-cell"));
    for ([_][]const u8{ "Store once. Remember every version.", "5 unique chunks · 9 references", "Illustrative example, not a performance benchmark.", "id=\"architecture\"", "id=\"capabilities\"", "id=\"use-cases\"", "id=\"quick-start\"", "kokob version .kokob history project document", "https://github.com/ivanUri/kokob", "platform durability and release gates remain open" }) |fragment| {
        try std.testing.expect(std.mem.indexOf(u8, page.body, fragment) != null);
    }
}

test "Koko IDL detail renders compiler architecture with qualified type mapping" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var page = try client.get("/projects/idl", &.{});
    defer page.deinit();
    try std.testing.expectEqual(w.Status.ok, page.status);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, page.body, "<h1"));
    try std.testing.expectEqual(@as(usize, 4), std.mem.count(u8, page.body, "class=\"idl-feature\""));
    for ([_][]const u8{ "A typed foundation for native bindings.", "id=\"example\"", "id=\"architecture\"", "id=\"capabilities\"", "id=\"integration\"", "id=\"quick-start\"", "not literal generated output", "Canonical IR", "zig build run -- check examples/calculator.idl", "https://github.com/ivanUri/koko-idl", "full WHATWG or engine conformance" }) |fragment| {
        try std.testing.expect(std.mem.indexOf(u8, page.body, fragment) != null);
    }
}

test "Koko V8 detail renders native bridge and experimental build scope" {
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    var page = try client.get("/projects/v8", &.{});
    defer page.deinit();
    try std.testing.expectEqual(w.Status.ok, page.status);
    try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, page.body, "<h1"));
    try std.testing.expectEqual(@as(usize, 6), std.mem.count(u8, page.body, "class=\"v8-feature\""));
    for ([_][]const u8{ "JavaScript execution. Native integration.", "id=\"architecture\"", "id=\"execution\"", "id=\"distribution\"", "id=\"quick-start\"", "libc_v8.a", "15.8.62.87", "v8.Script.compile", "bash scripts/build-prebuilt.sh release", "https://github.com/ivanUri/koko-v8", "Experimental migration", "not validated releases" }) |fragment| {
        try std.testing.expect(std.mem.indexOf(u8, page.body, fragment) != null);
    }
}

test "journal detail renders every article with stable server-side section links" {
    const legacy = @import("presentation/legacy_pages.zig");
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    for (posts.all) |post| {
        const path = try std.fmt.allocPrint(std.testing.allocator, "/blog/{s}", .{post.slug});
        defer std.testing.allocator.free(path);
        var response = try client.get(path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, response.body, "<h1 "));
        try std.testing.expect(std.mem.indexOf(u8, response.body, "class=\"journal-detail\"") != null);
        try std.testing.expect(std.mem.indexOf(u8, response.body, "class=\"blog-content journal-article\"") != null);
        try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, response.body, "aria-current=\"true\""));
        const fragment = (legacy.find(path) orelse unreachable).body;
        try std.testing.expect(std.mem.indexOf(u8, response.body, fragment) != null);
        var remaining = fragment;
        const prefix = "<h2 id=\"";
        while (std.mem.indexOf(u8, remaining, prefix)) |start| {
            remaining = remaining[start + prefix.len ..];
            const end = std.mem.indexOf(u8, remaining, "\">") orelse unreachable;
            const href = try std.fmt.allocPrint(std.testing.allocator, "href=\"#{s}\"", .{remaining[0..end]});
            defer std.testing.allocator.free(href);
            try std.testing.expect(std.mem.count(u8, response.body, href) >= 2);
            remaining = remaining[end + 2 ..];
        }
    }
}

test "ecosystem benchmark routes match the generated release registry" {
    const benchmarks = @import("presentation/benchmark_index.zig");
    const metadata = @import("seo/metadata.zig");
    const app = try w.App.init(&routes.all, &routes.middleware);
    const client = w.TestClient.init(std.testing.allocator, app);
    for (benchmarks.all) |entry| {
        var response = try client.get(entry.path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expect(std.mem.indexOf(u8, response.body, "class=\"bench-hub\"") != null);
        try std.testing.expectEqual(@as(usize, 1), std.mem.count(u8, response.body, "<h1 "));
        try std.testing.expectEqual(entry.indexable, (metadata.lookup(entry.path) orelse unreachable).indexable);
    }
    var unknown = try client.get("/benchmarks/unknown", &.{});
    defer unknown.deinit();
    try std.testing.expectEqual(w.Status.not_found, unknown.status);
}
