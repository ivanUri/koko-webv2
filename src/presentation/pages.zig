const std = @import("std");
const catalog = @import("../application/catalog.zig");

/// Only trusted, checked-in strings may enter these HTML fragment builders.
/// Never interpolate a request parameter or unchecked synchronized content.
pub fn layout(allocator: std.mem.Allocator, title: []const u8, body: []const u8) ![]const u8 {
    return std.fmt.allocPrint(allocator, "{s}{s}{s}{s}{s}", .{
        @embedFile("layout_start"), title, @embedFile("layout_body"), body, @embedFile("layout_end"),
    });
}

/// Group and role labels are checked-in text, not raw HTML.
fn groupName(name: []const u8) []const u8 {
    if (std.mem.eql(u8, name, "Libraries & Protocols")) return "Libraries &amp; Protocols";
    if (std.mem.eql(u8, name, "Research & Labs")) return "Research &amp; Labs";
    return name;
}

fn roleName(role: []const u8) []const u8 {
    if (std.mem.eql(u8, role, "Compiler & contracts")) return "Compiler &amp; contracts";
    return role;
}

fn card(writer: *std.Io.Writer, project: catalog.Project, flagship: bool) !void {
    if (flagship) {
        try writer.print("<a class=\"flagship-item\" href=\"/projects/{s}\"><span class=\"pillar-role\">{s}</span><div class=\"flagship-name\"><h3>{s}</h3><p>{s}</p></div><span class=\"flagship-arrow\" aria-hidden=\"true\">→</span></a>", .{ project.slug, roleName(project.role), project.name, project.description });
        return;
    }
    try writer.print("<a class=\"project project-card\" href=\"/projects/{s}\"><span class=\"pillar-role\">{s}</span><h3>{s}</h3><p>{s}</p>", .{ project.slug, roleName(project.role), project.name, project.description });
    if (project.status) |status| try writer.print("<span class=\"project-status\">{s}</span>", .{status});
    try writer.writeAll("<span class=\"project-more\">Explore project <span aria-hidden=\"true\">→</span></span></a>");
}

pub fn index(allocator: std.mem.Allocator, is_home: bool) ![]const u8 {
    var out: std.Io.Writer.Allocating = .init(allocator);
    defer out.deinit();
    if (is_home) {
        try out.writer.writeAll(@embedFile("content/home/hero.html"));
        try renderHomeCatalog(&out.writer);
        try out.writer.writeAll(@embedFile("content/home/evidence.html"));
        try out.writer.writeAll(@embedFile("content/home/developers.html"));
        try out.writer.writeAll(@embedFile("content/home/notes.html"));
    } else {
        try out.writer.writeAll("<div class=\"ecosystem-hero\"><h1>The Koko ecosystem</h1><p class=\"lead\">Discover the foundations, developer tools, libraries, products and research behind Koko.</p><div class=\"hero-actions\"><a href=\"/architecture\">View architecture →</a></div></div>");
        try renderCatalog(&out.writer, true);
    }
    return layout(allocator, if (is_home) "Koko — Native web infrastructure" else "Koko ecosystem", out.written());
}

/// Compact ASCII illustrations are decorative; the project name remains the link label.
fn foundationArt(slug: []const u8) []const u8 {
    if (std.mem.eql(u8, slug, "core")) return "   ┌──────┐\n  ╱      ╱│\n ┌──────┐ │\n │      │ ╱\n └──────┘";
    if (std.mem.eql(u8, slug, "web-framework")) return "       ┌──□\n       │\n □─────┼──□\n       │\n       └──□";
    if (std.mem.eql(u8, slug, "storage")) return "    ╱────╲\n  ╱        ╲\n  ╲────────╱\n  ╲────────╱\n    ╲────╱";
    return "{  · · ·  }";
}

/// V1-inspired centered editorial overview; the ecosystem route retains its catalog UI.
fn renderHomeCatalog(writer: *std.Io.Writer) !void {
    try writer.writeAll("<section id=\"flagship\" class=\"landing-section landing-container landing-foundations\"><div class=\"foundation-intro\"><p class=\"section-kicker\">// ECOSYSTEM</p><h2>One ecosystem. Four foundations.</h2><p>A cohesive set of projects for building, running and evolving web applications.</p></div><div class=\"flagship-list\">");
    for (catalog.all) |project| {
        if (!std.mem.eql(u8, project.group, catalog.groups[0].name)) continue;
        try writer.print("<a class=\"flagship-item\" href=\"/projects/{s}\"><pre class=\"foundation-art\" aria-hidden=\"true\">{s}</pre><div class=\"flagship-name\"><h3>{s}</h3><p>{s}</p></div><span class=\"flagship-arrow\"><span>Explore</span> <span aria-hidden=\"true\">→</span></span></a>", .{ project.slug, foundationArt(project.slug), project.name, project.description });
    }
    try writer.writeAll("</div></section><section id=\"features\" class=\"landing-section landing-container landing-components\"><div class=\"foundation-intro\"><h2>Build with Koko.</h2><p>Libraries, tools and applications for a native, modular developer experience.</p></div><div class=\"landing-build-grid\"><div class=\"component-directory\">");
    for (catalog.groups[1..]) |group| {
        try writer.print("<section id=\"{s}\" class=\"directory-group\"><h3>{s}</h3><div class=\"directory-list\">", .{ group.id, groupName(group.name) });
        for (catalog.all) |project| {
            if (!std.mem.eql(u8, project.group, group.name)) continue;
            try writer.print("<a class=\"directory-item\" href=\"/projects/{s}\"><div><strong>{s}</strong><p>{s}</p>", .{ project.slug, project.name, project.description });
            if (project.status) |status| try writer.print("<span class=\"directory-status\">{s}</span>", .{status});
            try writer.writeAll("</div><span class=\"directory-arrow\" aria-hidden=\"true\">→</span></a>");
        }
        try writer.writeAll("</div></section>");
    }
    try writer.writeAll("<a class=\"landing-link directory-all\" href=\"/ecosystem\">All projects →</a></div>");
    try writer.writeAll(@embedFile("content/home/sdk.html"));
    try writer.writeAll("</div></section>");
}

fn renderCatalog(writer: *std.Io.Writer, show_nav: bool) !void {
    if (show_nav) {
        try writer.writeAll("<nav class=\"ecosystem-nav\" aria-label=\"Project categories\">");
        for (catalog.groups) |group| {
            try writer.print("<a href=\"#{s}\">{s}</a>", .{ group.id, groupName(group.name) });
        }
        try writer.writeAll("</nav>");
    }
    for (catalog.groups, 0..) |group, i| {
        try writer.print("<section id=\"{s}\" class=\"ecosystem-section\"><div class=\"section-heading\"><h2>{s}</h2><p>{s}</p></div><div class=\"{s}\">", .{
            group.id, groupName(group.name), group.description, if (i == 0) "flagship-list" else "project-grid",
        });
        for (catalog.all) |project| {
            if (std.mem.eql(u8, project.group, group.name)) try card(writer, project, i == 0);
        }
        try writer.writeAll("</div></section>");
    }
}

pub fn detail(allocator: std.mem.Allocator, project: catalog.Project) ![]const u8 {
    var out: std.Io.Writer.Allocating = .init(allocator);
    defer out.deinit();
    try out.writer.print("<p class=\"project-breadcrumb\"><a href=\"/ecosystem\">Ecosystem</a> / {s}</p><div class=\"ecosystem-hero\"><span class=\"pillar-role\">{s}</span><h1>{s}</h1><p class=\"lead\">{s}</p>", .{ groupName(project.group), roleName(project.role), project.name, project.description });
    if (project.status) |status| try out.writer.print("<p class=\"project-status\">{s}</p>", .{status});
    try out.writer.print("<div class=\"hero-actions\"><a class=\"action\" href=\"{s}\">View source on GitHub</a>", .{project.repository});
    if (project.documentation) |url| try out.writer.print("<a href=\"{s}\">Project overview →</a>", .{url});
    try out.writer.writeAll("</div></div><section class=\"ecosystem-section\"><div class=\"section-heading\"><h2>Explore the ecosystem</h2><p>Discover the other foundational projects and how they fit together.</p></div><div class=\"flagship-list\">");
    for (catalog.all) |other| {
        if (std.mem.eql(u8, other.group, catalog.groups[0].name) and !std.mem.eql(u8, other.slug, project.slug)) try card(&out.writer, other, true);
    }
    try out.writer.writeAll("</div><div class=\"hero-actions\"><a href=\"/ecosystem\">All projects →</a><a href=\"/architecture\">Architecture →</a></div></section>");
    return layout(allocator, project.name, out.written());
}

pub fn architecture(allocator: std.mem.Allocator) ![]const u8 {
    var out: std.Io.Writer.Allocating = .init(allocator);
    defer out.deinit();
    try out.writer.writeAll("<div class=\"ecosystem-hero\"><h1>Architecture</h1><p class=\"lead\">Independent modules, explicit interfaces and native execution. Four pillars define the direction of Koko, not a mandatory dependency stack.</p></div><section class=\"ecosystem-section\"><div class=\"section-heading\"><h2>Four pillars</h2></div><div class=\"flagship-list\">");
    for (catalog.all) |project| {
        if (std.mem.eql(u8, project.group, catalog.groups[0].name)) try card(&out.writer, project, true);
    }
    try out.writer.writeAll("</div></section><section class=\"ecosystem-section\"><div class=\"section-heading\"><h2>How the pieces fit together</h2><p>Conceptual architecture; individual integrations may be under development.</p></div><div class=\"project-grid\"><article class=\"panel\"><h3>Execution</h3><p>Koko Core owns browser execution. Koko V8 provides JavaScript integration. SDK and Observatory are developer-facing tools.</p></article><article class=\"panel\"><h3>Applications</h3><p>KokoW handles web applications and APIs. Koko IDL can provide build-time contracts, while KokoB can supply versioned storage when needed.</p></article><article class=\"panel\"><h3>Reusable components</h3><p>WebSocket, MCP and Markdown are independent libraries. Applications compose only the components they need.</p></article><article class=\"panel\"><h3>Applied work</h3><p>KokoWatch explores product history. Research experiments remain separate from the foundations.</p></article></div><a class=\"action\" href=\"/ecosystem\">Browse all projects</a></section>");
    return layout(allocator, "Koko architecture", out.written());
}
