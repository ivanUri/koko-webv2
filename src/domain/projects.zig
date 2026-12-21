const std = @import("std");

pub const Project = struct {
    slug: []const u8,
    name: []const u8,
    group: []const u8,
    description: []const u8,
    repository: []const u8,
};

pub const all = [_]Project{
    .{ .slug = "core", .name = "Koko Core", .group = "Browser and Runtime", .description = "Programmable headless browser runtime.", .repository = "https://github.com/ivanUri/koko-core" },
    .{ .slug = "v8", .name = "Koko V8", .group = "Browser and Runtime", .description = "Native V8 bridge, builds and Zig bindings.", .repository = "https://github.com/ivanUri/koko-v8" },
    .{ .slug = "sdk", .name = "Koko SDK", .group = "Browser and Runtime", .description = "TypeScript automation and extraction APIs.", .repository = "https://github.com/ivanUri/koko-sdk" },
    .{ .slug = "observatory", .name = "Koko Observatory", .group = "Browser and Runtime", .description = "Runtime inspection and observability.", .repository = "https://github.com/ivanUri/koko-observatory" },
    .{ .slug = "web-framework", .name = "KokoW", .group = "Development and Storage", .description = "Native contract-first web framework in Zig.", .repository = "https://github.com/ivanUri/kokoW" },
    .{ .slug = "storage", .name = "KokoB", .group = "Development and Storage", .description = "Embedded versioned storage for changing data.", .repository = "https://github.com/ivanUri/kokob" },
    .{ .slug = "idl", .name = "Koko IDL", .group = "Development and Storage", .description = "Runtime-neutral WebIDL compiler infrastructure.", .repository = "https://github.com/ivanUri/koko-idl" },
    .{ .slug = "websocket", .name = "Koko WebSocket", .group = "Protocols and Libraries", .description = "Bounded WebSocket protocol implementation.", .repository = "https://github.com/ivanUri/koko-websocket" },
    .{ .slug = "mcp", .name = "Koko MCP", .group = "Protocols and Libraries", .description = "Native MCP and JSON-RPC library.", .repository = "https://github.com/ivanUri/koko-mcp" },
    .{ .slug = "markdown", .name = "Koko Markdown", .group = "Protocols and Libraries", .description = "Bounded HTML-to-Markdown conversion.", .repository = "https://github.com/ivanUri/koko-markdown" },
    .{ .slug = "watch", .name = "KokoWatch", .group = "Applications", .description = "Experimental product history application.", .repository = "https://github.com/ivanUri/kokoW/tree/main/koko-app" },
    .{ .slug = "captcha", .name = "Koko Captcha", .group = "Research", .description = "Experimental image recognition lab.", .repository = "https://github.com/ivanUri/koko-captcha" },
};

pub fn find(slug: []const u8) ?Project {
    for (all) |project| {
        if (std.mem.eql(u8, project.slug, slug)) return project;
    }
    return null;
}

test "project registry uses unique slugs" {
    for (all, 0..) |project, i| {
        for (all[0..i]) |previous| {
            try std.testing.expect(!std.mem.eql(u8, project.slug, previous.slug));
        }
        try std.testing.expect(find(project.slug) != null);
    }
    try std.testing.expect(find("unknown") == null);
}
