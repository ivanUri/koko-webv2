const std = @import("std");
const journal = @import("../domain/posts.zig");
pub const Page = struct { path: []const u8, title: []const u8, body: []const u8 };
const static_pages = [_]Page{
    .{ .path = "/core", .title = "Koko Core", .body = @embedFile("content/core.html") },
    .{ .path = "/sdk", .title = "Koko SDK", .body = @embedFile("content/sdk.html") },
    .{ .path = "/observatory", .title = "Koko Observatory", .body = @embedFile("content/observatory.html") },
    .{ .path = "/docs", .title = "Documentation", .body = @embedFile("content/docs.html") },
    .{ .path = "/docs/quickstart", .title = "Quick start", .body = @embedFile("content/docs--quickstart.html") },
    .{ .path = "/docs/sdk-quickstart", .title = "SDK quickstart", .body = @embedFile("content/docs--sdk-quickstart.html") },
    .{ .path = "/docs/agents-mcp", .title = "Agents &amp; MCP", .body = @embedFile("content/docs--agents-mcp.html") },
    .{ .path = "/docs/koko-fetch", .title = "koko-fetch CLI", .body = @embedFile("content/docs--koko-fetch.html") },
    .{ .path = "/docs/why-not-chromium", .title = "Why not Chromium?", .body = @embedFile("content/docs--why-not-chromium.html") },
    .{ .path = "/docs/architecture", .title = "Architecture layers", .body = @embedFile("content/docs--architecture.html") },
    .{ .path = "/docs/lifecycle", .title = "Lifecycle correctness", .body = @embedFile("content/docs--lifecycle.html") },
    .{ .path = "/docs/multi-session", .title = "Multi-session runtime", .body = @embedFile("content/docs--multi-session.html") },
    .{ .path = "/docs/cdp", .title = "CDP server", .body = @embedFile("content/docs--cdp.html") },
    .{ .path = "/docs/serve", .title = "Run CDP server", .body = @embedFile("content/docs--serve.html") },
    .{ .path = "/docs/mcp", .title = "MCP tools", .body = @embedFile("content/docs--mcp.html") },
    .{ .path = "/docs/lp-domain", .title = "LP CDP domain", .body = @embedFile("content/docs--lp-domain.html") },
    .{ .path = "/docs/profiles", .title = "Profiles &amp; fingerprints", .body = @embedFile("content/docs--profiles.html") },
    .{ .path = "/docs/browser-connect", .title = "Browser.connect()", .body = @embedFile("content/docs--browser-connect.html") },
    .{ .path = "/docs/page-locators", .title = "Page &amp; Locators", .body = @embedFile("content/docs--page-locators.html") },
    .{ .path = "/docs/agent-apis", .title = "Agent extraction APIs", .body = @embedFile("content/docs--agent-apis.html") },
    .{ .path = "/docs/playwright-migration", .title = "Playwright migration", .body = @embedFile("content/docs--playwright-migration.html") },
    .{ .path = "/docs/microbench", .title = "Microbench (local fixtures)", .body = @embedFile("content/docs--microbench.html") },
    .{ .path = "/docs/crawl-wikipedia", .title = "Wikipedia crawl", .body = @embedFile("content/docs--crawl-wikipedia.html") },
    .{ .path = "/docs/reproduce", .title = "Reproduce locally", .body = @embedFile("content/docs--reproduce.html") },
    .{ .path = "/docs/methodology", .title = "Methodology &amp; limitations", .body = @embedFile("content/docs--methodology.html") },
    .{ .path = "/docs/requirements", .title = "Requirements (Zig, V8)", .body = @embedFile("content/docs--requirements.html") },
    .{ .path = "/docs/build", .title = "Build from source", .body = @embedFile("content/docs--build.html") },
    .{ .path = "/docs/code-check", .title = "code-check tests", .body = @embedFile("content/docs--code-check.html") },
    .{ .path = "/docs/cdp-probes", .title = "CDP probes", .body = @embedFile("content/docs--cdp-probes.html") },
    .{ .path = "/docs/contributing", .title = "Contributing", .body = @embedFile("content/docs--contributing.html") },
    .{ .path = "/features", .title = "Features", .body = @embedFile("content/features.html") },
    .{ .path = "/how-it-works", .title = "How it works", .body = @embedFile("content/how-it-works.html") },
    .{ .path = "/use-cases", .title = "Use cases", .body = @embedFile("content/use-cases.html") },
    .{ .path = "/compare", .title = "Compare runtimes", .body = @embedFile("content/compare.html") },
    .{ .path = "/changelog", .title = "Changelog", .body = @embedFile("content/changelog.html") },
    .{ .path = "/status", .title = "Project status", .body = @embedFile("content/status.html") },
    .{ .path = "/security", .title = "Security", .body = @embedFile("content/security.html") },
    .{ .path = "/license", .title = "Licenses", .body = @embedFile("content/license.html") },
    .{ .path = "/roadmap", .title = "Roadmap", .body = @embedFile("content/roadmap.html") },
    .{ .path = "/benchmarks", .title = "Benchmarks", .body = @embedFile("content/benchmarks.html") },
    .{ .path = "/compatibility", .title = "WebIDL compatibility", .body = @embedFile("content/compatibility.html") },
};
const post_pages = blk: {
    var pages: [journal.all.len]Page = undefined;
    for (journal.all, 0..) |post, i| pages[i] = .{
        .path = "/blog/" ++ post.slug,
        .title = post.title,
        .body = @embedFile("content/blog--" ++ post.slug ++ ".html"),
    };
    break :blk pages;
};

pub const all = static_pages ++ post_pages;

pub fn find(path: []const u8) ?Page {
    for (all) |page| {
        if (std.mem.eql(u8, page.path, path)) return page;
    }
    return null;
}
