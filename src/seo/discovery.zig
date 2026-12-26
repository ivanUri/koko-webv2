const std = @import("std");
const metadata = @import("metadata.zig");

const Group = enum { overview, projects, documentation, evidence, engineering, optional };

fn groupFor(path: []const u8) Group {
    if (std.mem.startsWith(u8, path, "/docs")) return .documentation;
    if (std.mem.startsWith(u8, path, "/projects/") or std.mem.eql(u8, path, "/core") or std.mem.eql(u8, path, "/sdk") or std.mem.eql(u8, path, "/observatory")) return .projects;
    if (std.mem.startsWith(u8, path, "/blog")) return .engineering;
    if (std.mem.startsWith(u8, path, "/benchmarks/")) return .evidence;
    for ([_][]const u8{ "/benchmarks", "/compatibility", "/status", "/compare", "/changelog", "/roadmap" }) |p| {
        if (std.mem.eql(u8, path, p)) return .evidence;
    }
    for ([_][]const u8{ "/security", "/license" }) |p| {
        if (std.mem.eql(u8, path, p)) return .optional;
    }
    return .overview;
}

pub fn llms(allocator: std.mem.Allocator, production: bool) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    try out.appendSlice(allocator, "# Koko\n\n> Native infrastructure for the web: independent Zig projects for browser execution, applications, versioned storage, interface contracts and developer tools.\n\n");
    if (!production) {
        try out.appendSlice(allocator, "Preview instance. Use the canonical production site for public documentation.\n");
        return out.toOwnedSlice(allocator);
    }
    const headings = [_]struct { group: Group, title: []const u8 }{
        .{ .group = .overview, .title = "Overview" },
        .{ .group = .projects, .title = "Projects" },
        .{ .group = .documentation, .title = "Documentation" },
        .{ .group = .evidence, .title = "Engineering evidence and status" },
        .{ .group = .engineering, .title = "Engineering notes" },
        .{ .group = .optional, .title = "Optional" },
    };
    for (headings) |heading| {
        try out.appendSlice(allocator, "## ");
        try out.appendSlice(allocator, heading.title);
        try out.appendSlice(allocator, "\n\n");
        for (metadata.entries) |entry| {
            if (!entry.indexable or groupFor(entry.path) != heading.group) continue;
            try out.appendSlice(allocator, "- [");
            const title = if (std.mem.endsWith(u8, entry.title, " | Koko")) entry.title[0 .. entry.title.len - " | Koko".len] else entry.title;
            for (title) |ch| {
                if (ch == '[' or ch == ']' or ch == '\\') try out.append(allocator, '\\');
                try out.append(allocator, ch);
            }
            try out.appendSlice(allocator, "](");
            try out.appendSlice(allocator, metadata.origin);
            try out.appendSlice(allocator, entry.path);
            try out.appendSlice(allocator, "): ");
            try out.appendSlice(allocator, entry.description);
            try out.append(allocator, '\n');
        }
        try out.append(allocator, '\n');
    }
    return out.toOwnedSlice(allocator);
}
