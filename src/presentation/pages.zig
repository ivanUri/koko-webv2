const std = @import("std");
const w = @import("kokow");
const catalog = @import("../application/catalog.zig");

const ProjectView = struct {
    slug: []const u8,
    name: []const u8,
    group: []const u8,
    role: []const u8,
    description: []const u8,
    href: w.SafeUrl,
    repository: w.SafeUrl,
    status: ?[]const u8,
    documentation: ?w.SafeUrl,
    art: ?[]const u8,
    starts_group: bool,
    registry_status: []const u8,
};

const GroupView = struct {
    id: []const u8,
    anchor: w.SafeUrl,
    name: []const u8,
    description: []const u8,
    rowspan: []const u8,
    projects: []const ProjectView,
};

const CatalogViews = struct {
    all: []const ProjectView,
    flagships: []const ProjectView,
    groups: []const GroupView,
};

const HomeModel = struct {
    title: []const u8,
    hero: w.TrustedHtml,
    evidence: w.TrustedHtml,
    developers: w.TrustedHtml,
    notes: w.TrustedHtml,
    sdk: w.TrustedHtml,
    flagships: []const ProjectView,
    groups: []const GroupView,
};

const CatalogModel = struct {
    title: []const u8,
    show_nav: bool,
    groups: []const GroupView,
};

const DetailModel = struct {
    title: []const u8,
    project: ProjectView,
    related: []const ProjectView,
};

const ArchitectureModel = struct {
    title: []const u8,
    flagships: []const ProjectView,
};

const LegacyModel = struct {
    title: []const u8,
    body: w.TrustedHtml,
};

const layout_source = @embedFile("templates/layout.html");
const HomePage = w.web.template.Layout(layout_source, @embedFile("templates/home.html"), HomeModel);
const CatalogPage = w.web.template.Layout(layout_source, @embedFile("templates/ecosystem.html"), CatalogModel);
const DetailPage = w.web.template.Layout(layout_source, @embedFile("templates/detail.html"), DetailModel);
const ArchitecturePage = w.web.template.Layout(layout_source, @embedFile("templates/architecture.html"), ArchitectureModel);
const LegacyPage = w.web.template.Layout(layout_source, @embedFile("templates/legacy.html"), LegacyModel);

fn secure(response: w.Response) w.Response {
    var result = response;
    result.headers = &.{
        .{ .name = "content-security-policy", .value = "default-src 'none'; style-src 'self'; script-src 'self'; font-src 'self'; img-src 'self' data:; base-uri 'none'; frame-ancestors 'none'; form-action 'none'" },
        .{ .name = "x-content-type-options", .value = "nosniff" },
        .{ .name = "referrer-policy", .value = "no-referrer" },
        .{ .name = "x-robots-tag", .value = "noindex, nofollow" },
    };
    return result;
}

fn groupName(name: []const u8) []const u8 {
    return name;
}

fn roleName(role: []const u8) []const u8 {
    return role;
}

fn foundationArt(slug: []const u8) []const u8 {
    if (std.mem.eql(u8, slug, "core")) return "   ┌──────┐\n  ╱      ╱│\n ┌──────┐ │\n │      │ ╱\n └──────┘";
    if (std.mem.eql(u8, slug, "web-framework")) return "       ┌──□\n       │\n □─────┼──□\n       │\n       └──□";
    if (std.mem.eql(u8, slug, "storage")) return "    ╱────╲\n  ╱        ╲\n  ╲────────╱\n  ╲────────╱\n    ╲────╱";
    return "{  · · ·  }";
}

fn makeStaticView(comptime project: catalog.Project, comptime flagship: bool, comptime starts_group: bool) ProjectView {
    const href = std.fmt.comptimePrint("/projects/{s}", .{project.slug});
    return .{
        .slug = project.slug,
        .name = project.name,
        .group = groupName(project.group),
        .role = roleName(project.role),
        .description = project.description,
        .href = w.SafeUrl.initComptime(href),
        .repository = w.SafeUrl.initComptime(project.repository),
        .status = project.status,
        .documentation = if (project.documentation) |value| w.SafeUrl.initComptime(value) else null,
        .art = if (flagship) foundationArt(project.slug) else null,
        .starts_group = starts_group,
        .registry_status = project.status orelse "—",
    };
}

const static_all: [catalog.all.len]ProjectView = blk: {
    @setEvalBranchQuota(50_000);
    var views: [catalog.all.len]ProjectView = undefined;
    for (catalog.all, 0..) |project, view_index| {
        const starts_group = view_index == 0 or !std.mem.eql(u8, project.group, catalog.all[view_index - 1].group);
        views[view_index] = makeStaticView(project, std.mem.eql(u8, project.group, catalog.groups[0].name), starts_group);
    }
    break :blk views;
};

const flagship_count = blk: {
    var count: usize = 0;
    for (catalog.all) |project| {
        if (std.mem.eql(u8, project.group, catalog.groups[0].name)) count += 1;
    }
    break :blk count;
};

const static_flagships: [flagship_count]ProjectView = blk: {
    var views: [flagship_count]ProjectView = undefined;
    var flagship_index: usize = 0;
    for (catalog.all) |project| {
        if (!std.mem.eql(u8, project.group, catalog.groups[0].name)) continue;
        views[flagship_index] = makeStaticView(project, true, flagship_index == 0);
        flagship_index += 1;
    }
    if (flagship_index != views.len) @compileError("catalog flagship count changed; update static view bound");
    break :blk views;
};

const static_groups: [catalog.groups.len]GroupView = blk: {
    @setEvalBranchQuota(50_000);
    var result: [catalog.groups.len]GroupView = undefined;
    for (catalog.groups, 0..) |group, group_index| {
        var start: usize = 0;
        var count: usize = 0;
        var ended = false;
        for (catalog.all, 0..) |project, project_index| {
            const matches = std.mem.eql(u8, project.group, group.name);
            if (matches and ended) @compileError("catalog projects must remain grouped for static views");
            if (matches) {
                if (count == 0) start = project_index;
                count += 1;
            } else if (count != 0) {
                ended = true;
            }
        }
        const anchor = std.fmt.comptimePrint("#{s}", .{group.id});
        result[group_index] = .{
            .id = group.id,
            .anchor = w.SafeUrl.initComptime(anchor),
            .name = groupName(group.name),
            .description = group.description,
            .rowspan = std.fmt.comptimePrint("{d}", .{count}),
            .projects = static_all[start .. start + count],
        };
    }
    break :blk result;
};

const static_views = CatalogViews{
    .all = &static_all,
    .flagships = &static_flagships,
    .groups = &static_groups,
};

pub fn index(allocator: std.mem.Allocator, is_home: bool) ![]const u8 {
    const views = static_views;
    if (is_home) {
        const model = HomeModel{
            .title = "Koko - Native web infrastructure",
            .hero = w.web.template.trusted(@embedFile("content/home/hero.html")),
            .evidence = w.web.template.trusted(@embedFile("content/home/evidence.html")),
            .developers = w.web.template.trusted(@embedFile("content/home/developers.html")),
            .notes = w.web.template.trusted(@embedFile("content/home/notes.html")),
            .sdk = w.web.template.trusted(@embedFile("content/home/sdk.html")),
            .flagships = views.flagships,
            .groups = views.groups[1..],
        };
        return HomePage.renderAlloc(allocator, &model);
    }
    const model = CatalogModel{ .title = "Koko ecosystem", .show_nav = true, .groups = views.groups };
    return CatalogPage.renderAlloc(allocator, &model);
}

pub fn detail(allocator: std.mem.Allocator, project: catalog.Project) ![]const u8 {
    var current: ?ProjectView = null;
    for (static_views.all) |view| {
        if (std.mem.eql(u8, view.slug, project.slug)) current = view;
    }
    const selected = current orelse return error.UnknownProject;
    const selected_is_flagship = std.mem.eql(u8, selected.group, catalog.groups[0].name);
    var related_storage: [static_views.flagships.len]ProjectView = undefined;
    var related_index: usize = 0;
    for (static_views.flagships) |view| {
        if (std.mem.eql(u8, view.slug, selected.slug)) continue;
        related_storage[related_index] = view;
        related_index += 1;
    }
    const expected_related = static_views.flagships.len - @as(usize, @intFromBool(selected_is_flagship));
    if (related_index != expected_related) return error.InvalidCatalog;
    const model = DetailModel{ .title = selected.name, .project = selected, .related = related_storage[0..related_index] };
    return DetailPage.renderAlloc(allocator, &model);
}

pub fn architecture(allocator: std.mem.Allocator) ![]const u8 {
    const model = ArchitectureModel{ .title = "Koko architecture", .flagships = static_views.flagships };
    return ArchitecturePage.renderAlloc(allocator, &model);
}

pub fn architectureStreaming(ctx: *w.Context) !w.Response {
    const model = ArchitectureModel{ .title = "Koko architecture", .flagships = static_views.flagships };
    return ArchitecturePage.streaming(ctx.allocator, model);
}

pub fn legacy(allocator: std.mem.Allocator, title: []const u8, body: []const u8) ![]const u8 {
    const model = LegacyModel{ .title = title, .body = w.web.template.trusted(body) };
    return LegacyPage.renderAlloc(allocator, &model);
}
