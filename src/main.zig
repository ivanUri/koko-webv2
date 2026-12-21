const std = @import("std");
const w = @import("kokow");
const routes = @import("interfaces/http/routes.zig");

pub fn main(init: std.process.Init) !void {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const port: u16 = if (args.len > 1) try std.fmt.parseInt(u16, args[1], 10) else 8080;
    if (port == 0) return error.InvalidPort;
    const address = try std.Io.net.IpAddress.parse("127.0.0.1", port);
    const app = try w.App.init(&routes.all, &.{});
    var controller = w.server.ShutdownController.init(init.io);
    var signals = try w.runtime.signals.ProcessSignals.install(&controller);
    defer signals.deinit();
    std.log.info("Koko Web V2 (development) on http://127.0.0.1:{d}", .{port});
    try w.server.serveWithShutdown(init.io, init.gpa, address, app, .{
        .request_timeout_ms = 5000,
        .write_timeout_ms = 5000,
        .shutdown_timeout_ms = 1000,
    }, &controller);
}

test "native website routes" {
    const app = try w.App.init(&routes.all, &.{});
    const client = w.TestClient.init(std.testing.allocator, app);
    for ([_][]const u8{ "/", "/ecosystem", "/architecture", "/projects/core", "/core", "/sdk", "/observatory", "/health", "/api/v1/projects", "/assets/site.css", "/robots.txt" }) |path| {
        var response = try client.get(path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expect(response.body.len > 0);
    }
    var missing = try client.get("/projects/unknown", &.{});
    defer missing.deinit();
    try std.testing.expectEqual(w.Status.not_found, missing.status);
    var page = try client.get("/", &.{});
    defer page.deinit();
    try std.testing.expect(std.mem.indexOf(u8, page.body, "Native infrastructure") != null);
    try std.testing.expect(page.header("content-security-policy") != null);
}

test "every migrated content route resolves and dynamic unknowns fail" {
    const legacy = @import("presentation/legacy_pages.zig");
    const app = try w.App.init(&routes.all, &.{});
    const client = w.TestClient.init(std.testing.allocator, app);
    for (legacy.all) |page| {
        var response = try client.get(page.path, &.{});
        defer response.deinit();
        try std.testing.expectEqual(w.Status.ok, response.status);
        try std.testing.expect(response.body.len > 0);
    }
    for ([_][]const u8{ "/docs/unknown", "/blog/unknown", "/blog/category/unknown" }) |path| {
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
}
