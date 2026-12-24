const std = @import("std");
const w = @import("kokow");
const registry = @import("docs_registry.zig");
const projects = @import("../domain/projects.zig");

const EntryView = struct {
    href: w.SafeUrl,
    title: []const u8,
    description: []const u8,
    current: []const u8 = "false",
    action: []const u8 = "Read guide",
    icon: []const u8 = "",
    project_label: []const u8 = "",
};
const GroupView = struct {
    id: []const u8,
    label: []const u8,
    entries: []const EntryView,
};
const Model = struct {
    seo_head: w.TrustedHtml,
    body: w.TrustedHtml,
    hub: bool,
    scoped: bool,
    project_index: bool,
    detail: bool,
    overview_current: []const u8,
    project_current: []const u8,
    title: []const u8,
    project_name: []const u8,
    project_href: w.SafeUrl,
    repository: w.SafeUrl,
    groups: []const GroupView,
    project_groups: []const GroupView,
    search_entries: []const EntryView,
    toc: []const registry.Link,
};

const Page = w.web.template.Layout(@embedFile("templates/layout.html"), @embedFile("templates/docs.html"), Model);

pub fn projectOwner(slug: []const u8) ?registry.Owner {
    if (std.mem.eql(u8, slug, "core")) return .core;
    if (std.mem.eql(u8, slug, "sdk")) return .sdk;
    return null;
}

fn ownerPath(project: registry.Owner) []const u8 {
    return switch (project) {
        .core => "/docs/projects/core",
        .sdk => "/docs/projects/sdk",
    };
}

fn ownerName(project: registry.Owner) []const u8 {
    return switch (project) {
        .core => "Koko Core",
        .sdk => "Koko SDK",
    };
}

fn ownerHref(project: registry.Owner) w.SafeUrl {
    return switch (project) {
        .core => comptime w.SafeUrl.initComptime("/docs/projects/core"),
        .sdk => comptime w.SafeUrl.initComptime("/docs/projects/sdk"),
    };
}

fn ownerRepo(project: registry.Owner) w.SafeUrl {
    return switch (project) {
        .core => comptime w.SafeUrl.initComptime("https://github.com/ivanUri/koko-core"),
        .sdk => comptime w.SafeUrl.initComptime("https://github.com/ivanUri/koko-sdk"),
    };
}

fn hubEntry(comptime slug: []const u8, comptime icon: []const u8) EntryView {
    const item = comptime projects.find(slug) orelse @compileError("Unknown docs project");
    const local = comptime projectOwner(slug);
    return .{
        .href = if (local) |project| ownerHref(project) else w.SafeUrl.initComptime(item.repository),
        .title = item.name,
        .description = item.description,
        .icon = icon,
        .action = if (local != null) "Open docs →" else "Repository docs ↗",
    };
}

const hub_groups = blk: {
    @setEvalBranchQuota(50_000);
    break :blk [_]GroupView{
    .{ .id = "infrastructure", .label = "Core infrastructure", .entries = &.{
        hubEntry("core", "◇"), hubEntry("web-framework", "▤"), hubEntry("storage", "▱"),
        hubEntry("idl", "</>"), hubEntry("v8", "V8"),
    } },
    .{ .id = "developer-tools", .label = "Developer tools", .entries = &.{
        hubEntry("sdk", "⌘"), hubEntry("observatory", "◎"),
    } },
    .{ .id = "libraries", .label = "Libraries & protocols", .entries = &.{
        hubEntry("markdown", "▤"), hubEntry("websocket", "↔"), hubEntry("mcp", "◇"),
    } },
    .{ .id = "applications-labs", .label = "Applications & labs", .entries = &.{
        hubEntry("watch", "↗"), hubEntry("captcha", "▧"),
    } },
    };
};

const hub_toc = [_]registry.Link{
    .{ .href = w.SafeUrl.initComptime("#infrastructure"), .label = "Core infrastructure" },
    .{ .href = w.SafeUrl.initComptime("#developer-tools"), .label = "Developer tools" },
    .{ .href = w.SafeUrl.initComptime("#libraries"), .label = "Libraries & protocols" },
    .{ .href = w.SafeUrl.initComptime("#applications-labs"), .label = "Applications & labs" },
};

fn entryView(entry: registry.Entry, current: bool) EntryView {
    return .{
        .href = entry.href,
        .title = entry.title,
        .description = entry.description,
        .current = if (current) "page" else "false",
        .project_label = ownerName(registry.owner(entry.path)),
    };
}

pub fn render(allocator: std.mem.Allocator, path: []const u8, body: []const u8, seo_head: w.TrustedHtml) ![]const u8 {
    const hub = std.mem.eql(u8, path, "/docs");
    var selected: registry.Owner = .core;
    var project_index = false;
    var found = hub;
    var title: []const u8 = "Overview";
    var toc: []const registry.Link = &hub_toc;
    if (!hub) {
        for ([_]registry.Owner{ .core, .sdk }) |project| {
            if (std.mem.eql(u8, path, ownerPath(project))) {
                selected = project;
                project_index = true;
                found = true;
                title = ownerName(project);
            }
        }
        if (!project_index) {
            for (registry.groups) |group| {
                for (group.entries) |entry| {
                    if (std.mem.eql(u8, path, entry.path)) {
                        selected = registry.owner(entry.path);
                        title = entry.title;
                        toc = entry.sections;
                        found = true;
                    }
                }
            }
        }
    }
    if (!found) return error.UnknownDocumentationPage;

    var entries: [registry.entry_count]EntryView = undefined;
    var search_entries: [registry.entry_count]EntryView = undefined;
    var groups: [registry.groups.len]GroupView = undefined;
    var project_toc: [registry.groups.len]registry.Link = undefined;
    var offset: usize = 0;
    var search_count: usize = 0;
    var group_count: usize = 0;
    for (registry.groups) |group| {
        const start = offset;
        for (group.entries) |entry| {
            const view = entryView(entry, std.mem.eql(u8, path, entry.path));
            if (hub) {
                search_entries[search_count] = view;
                search_count += 1;
            } else if (registry.owner(entry.path) == selected) {
                entries[offset] = view;
                offset += 1;
            }
        }
        if (offset > start) {
            groups[group_count] = .{ .id = group.id, .label = group.label, .entries = entries[start..offset] };
            project_toc[group_count] = .{ .href = group.href, .label = group.label };
            group_count += 1;
        }
    }
    if (project_index) toc = project_toc[0..group_count];
    const model = Model{
        .seo_head = seo_head,
        .body = w.web.template.trusted(body),
        .hub = hub,
        .scoped = !hub,
        .project_index = project_index,
        .detail = !hub and !project_index,
        .overview_current = if (hub) "page" else "false",
        .project_current = if (project_index) "page" else "false",
        .title = title,
        .project_name = ownerName(selected),
        .project_href = ownerHref(selected),
        .repository = ownerRepo(selected),
        .groups = if (hub) &hub_groups else groups[0..group_count],
        .project_groups = &hub_groups,
        .search_entries = search_entries[0..search_count],
        .toc = toc,
    };
    return Page.renderAlloc(allocator, &model);
}

test "docs hub includes each catalog project once" {
    var count: usize = 0;
    for (hub_groups) |group| count += group.entries.len;
    try std.testing.expectEqual(projects.all.len, count);
    try std.testing.expectEqual(@as(usize, 6), registry.ownerCount(.sdk));
    try std.testing.expectEqual(registry.entry_count - 6, registry.ownerCount(.core));
}
