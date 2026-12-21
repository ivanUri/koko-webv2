const std = @import("std");

pub const Group = struct {
    id: []const u8,
    name: []const u8,
    description: []const u8,
};

pub const groups = [_]Group{
    .{ .id = "flagship", .name = "Flagship", .description = "Four foundational pillars for execution, applications, storage and contracts." },
    .{ .id = "developer-tools", .name = "Developer Tools", .description = "Build with Koko and inspect what happens at runtime." },
    .{ .id = "libraries", .name = "Libraries & Protocols", .description = "Independent native components for web and agent infrastructure." },
    .{ .id = "applications", .name = "Applications", .description = "Real-world products built around the ecosystem." },
    .{ .id = "research", .name = "Research & Labs", .description = "Experimental work, separate from the core product portfolio." },
};

pub const Project = struct {
    slug: []const u8,
    name: []const u8,
    group: []const u8,
    role: []const u8,
    description: []const u8,
    repository: []const u8,
    status: ?[]const u8 = null,
    documentation: ?[]const u8 = null,
};

pub const all = [_]Project{
    .{ .slug = "core", .name = "Koko Core", .group = groups[0].name, .role = "Execution", .description = "Programmable browser runtime for web execution, extraction and AI agents.", .repository = "https://github.com/ivanUri/koko-core", .documentation = "/core" },
    .{ .slug = "web-framework", .name = "KokoW", .group = groups[0].name, .role = "Application", .description = "Native, contract-first web framework in Zig for building applications and APIs.", .repository = "https://github.com/ivanUri/kokoW" },
    .{ .slug = "storage", .name = "KokoB", .group = groups[0].name, .role = "Storage", .description = "Versioned storage engine for preserving and querying changes over time.", .repository = "https://github.com/ivanUri/kokob" },
    .{ .slug = "idl", .name = "Koko IDL", .group = groups[0].name, .role = "Compiler & contracts", .description = "Runtime-neutral WebIDL modeling, validation and binding generation infrastructure.", .repository = "https://github.com/ivanUri/koko-idl" },
    .{ .slug = "sdk", .name = "Koko SDK", .group = groups[1].name, .role = "Integration", .description = "TypeScript automation and extraction APIs for developers.", .repository = "https://github.com/ivanUri/koko-sdk", .documentation = "/sdk" },
    .{ .slug = "observatory", .name = "Koko Observatory", .group = groups[1].name, .role = "Observability", .description = "Runtime inspection and observability.", .repository = "https://github.com/ivanUri/koko-observatory", .documentation = "/observatory" },
    .{ .slug = "websocket", .name = "Koko WebSocket", .group = groups[2].name, .role = "Transport", .description = "Bounded WebSocket protocol implementation.", .repository = "https://github.com/ivanUri/koko-websocket" },
    .{ .slug = "mcp", .name = "Koko MCP", .group = groups[2].name, .role = "Agent protocols", .description = "Native MCP and JSON-RPC library.", .repository = "https://github.com/ivanUri/koko-mcp" },
    .{ .slug = "markdown", .name = "Koko Markdown", .group = groups[2].name, .role = "Content extraction", .description = "Bounded HTML-to-Markdown conversion.", .repository = "https://github.com/ivanUri/koko-markdown" },
    .{ .slug = "v8", .name = "Koko V8", .group = groups[2].name, .role = "JavaScript engine integration", .description = "Native V8 bridge, builds and Zig bindings.", .repository = "https://github.com/ivanUri/koko-v8" },
    .{ .slug = "watch", .name = "KokoWatch", .group = groups[3].name, .role = "Product history", .description = "An application for tracking product changes and price history over time.", .repository = "https://github.com/ivanUri/kokoW/tree/main/koko-app", .status = "In development" },
    .{ .slug = "captcha", .name = "Koko Captcha", .group = groups[4].name, .role = "Image recognition research", .description = "Experimental image recognition lab for controlled test environments.", .repository = "https://github.com/ivanUri/koko-captcha", .status = "Experimental" },
};

pub fn find(slug: []const u8) ?Project {
    for (all) |project| {
        if (std.mem.eql(u8, project.slug, slug)) return project;
    }
    return null;
}

test "project registry uses unique slugs and known groups" {
    var counts: [groups.len]usize = undefined;
    @memset(&counts, 0);
    for (all, 0..) |project, i| {
        for (all[0..i]) |previous| {
            try std.testing.expect(!std.mem.eql(u8, project.slug, previous.slug));
        }
        try std.testing.expect(find(project.slug) != null);
        var matches: usize = 0;
        for (groups, 0..) |group, g| {
            if (std.mem.eql(u8, group.name, project.group)) {
                counts[g] += 1;
                matches += 1;
            }
        }
        try std.testing.expectEqual(@as(usize, 1), matches);
    }
    try std.testing.expectEqualSlices(usize, &.{ 4, 2, 4, 1, 1 }, &counts);
    try std.testing.expect(find("unknown") == null);
}
