const std = @import("std");
const catalog = @import("../application/catalog.zig");

/// Only trusted, checked-in strings may enter these HTML fragment builders.
/// Never interpolate a request parameter or unchecked synchronized content.
pub fn layout(allocator: std.mem.Allocator, title: []const u8, body: []const u8) ![]const u8 {
    return std.fmt.allocPrint(allocator, "{s}{s}{s}{s}{s}", .{
        @embedFile("layout_start"), title, @embedFile("layout_body"), body, @embedFile("layout_end"),
    });
}

pub fn index(allocator: std.mem.Allocator, is_home: bool) ![]const u8 {
    var out: std.Io.Writer.Allocating = .init(allocator);
    defer out.deinit();
    if (is_home) {
        try out.writer.writeAll("<h1>Native infrastructure for the modern web.</h1><p class=\"lead\">A family of independently usable tools for web execution, application development, protocols and versioned storage.</p><a class=\"action\" href=\"/ecosystem\">Explore ecosystem</a><h2>Projects</h2>");
    } else {
        try out.writer.writeAll("<h1>The Koko ecosystem</h1><p class=\"lead\">Explore the independent projects and their responsibilities.</p>");
    }
    try out.writer.writeAll("<div class=\"grid\">");
    for (catalog.all) |project| {
        try out.writer.print("<a class=\"project\" href=\"/projects/{s}\"><span class=\"group\">{s}</span><strong>{s}</strong><p>{s}</p></a>", .{ project.slug, project.group, project.name, project.description });
    }
    try out.writer.writeAll("</div>");
    return layout(allocator, if (is_home) "Koko — Native web infrastructure" else "Koko ecosystem", out.written());
}

pub fn detail(allocator: std.mem.Allocator, project: catalog.Project) ![]const u8 {
    const body = try std.fmt.allocPrint(allocator, "<span class=\"group\">{s}</span><h1>{s}</h1><p class=\"lead\">{s}</p><a class=\"action\" href=\"{s}\">Source and documentation</a><p><a href=\"/ecosystem\">All projects</a></p>", .{ project.group, project.name, project.description, project.repository });
    defer allocator.free(body);
    return layout(allocator, project.name, body);
}

pub fn architecture(allocator: std.mem.Allocator) ![]const u8 {
    return layout(allocator, "Koko architecture",
        "<h1>Architecture</h1><p class=\"lead\">Independent modules, explicit interfaces and native execution.</p><h2>Execution</h2><p>Koko Core owns browser execution; V8 provides JavaScript execution. The SDK and Observatory communicate with the runtime.</p><h2>Web applications</h2><p>KokoW owns web transport and application composition. Koko IDL is an optional build-time contract compiler. KokoB provides versioned storage when an application needs history.</p><h2>Reusable protocols</h2><p>WebSocket, MCP and Markdown are independent libraries. Applications compose only the components they actually need.</p>");
}
