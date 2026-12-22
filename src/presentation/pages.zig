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
    card_class: []const u8,
};

const GroupView = struct {
    id: []const u8,
    anchor: w.SafeUrl,
    name: []const u8,
    description: []const u8,
    layout: []const u8,
    projects: []const ProjectView,
};

const CatalogViews = struct {
    all: []ProjectView,
    flagships: []ProjectView,
    groups: []GroupView,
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

fn makeView(allocator: std.mem.Allocator, project: catalog.Project, flagship: bool) !ProjectView {
    const href_bytes = try std.fmt.allocPrint(allocator, "/projects/{s}", .{project.slug});
    const documentation = if (project.documentation) |value| try w.SafeUrl.init(value) else null;
    return .{
        .slug = project.slug,
        .name = project.name,
        .group = groupName(project.group),
        .role = roleName(project.role),
        .description = project.description,
        .href = try w.SafeUrl.init(href_bytes),
        .repository = try w.SafeUrl.init(project.repository),
        .status = project.status,
        .documentation = documentation,
        .art = if (flagship) foundationArt(project.slug) else null,
        .card_class = if (flagship) "flagship-item" else "project project-card",
    };
}

fn buildViews(allocator: std.mem.Allocator) !CatalogViews {
    const views = try allocator.alloc(ProjectView, catalog.all.len);
    var flagship_count: usize = 0;
    for (catalog.all) |project| {
        if (std.mem.eql(u8, project.group, catalog.groups[0].name)) flagship_count += 1;
    }
    const flagships = try allocator.alloc(ProjectView, flagship_count);
    var flagship_index: usize = 0;
    for (catalog.all, 0..) |project, i| {
        const flagship = std.mem.eql(u8, project.group, catalog.groups[0].name);
        views[i] = try makeView(allocator, project, flagship);
        if (flagship) {
            flagships[flagship_index] = views[i];
            flagship_index += 1;
        }
    }

    const groups = try allocator.alloc(GroupView, catalog.groups.len);
    for (catalog.groups, 0..) |group, group_index| {
        var count: usize = 0;
        for (catalog.all) |project| {
            if (std.mem.eql(u8, project.group, group.name)) count += 1;
        }
        const grouped = try allocator.alloc(ProjectView, count);
        var grouped_index: usize = 0;
        for (catalog.all, 0..) |project, project_index| {
            if (!std.mem.eql(u8, project.group, group.name)) continue;
            grouped[grouped_index] = views[project_index];
            grouped_index += 1;
        }
        groups[group_index] = .{
            .id = group.id,
            .anchor = try w.SafeUrl.init(try std.fmt.allocPrint(allocator, "#{s}", .{group.id})),
            .name = groupName(group.name),
            .description = group.description,
            .layout = if (group_index == 0) "flagship-list" else "project-grid",
            .projects = grouped,
        };
    }
    return .{ .all = views, .flagships = flagships, .groups = groups };
}

pub fn index(allocator: std.mem.Allocator, is_home: bool) ![]const u8 {
    const views = try buildViews(allocator);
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
    const views = try buildViews(allocator);
    var current: ?ProjectView = null;
    for (views.all) |view| {
        if (std.mem.eql(u8, view.slug, project.slug)) current = view;
    }
    const selected = current orelse return error.UnknownProject;
    const selected_is_flagship = std.mem.eql(u8, selected.group, catalog.groups[0].name);
    const related = try allocator.alloc(ProjectView, views.flagships.len - @as(usize, @intFromBool(selected_is_flagship)));
    var related_index: usize = 0;
    for (views.flagships) |view| {
        if (std.mem.eql(u8, view.slug, selected.slug)) continue;
        related[related_index] = view;
        related_index += 1;
    }
    const model = DetailModel{ .title = selected.name, .project = selected, .related = related };
    return DetailPage.renderAlloc(allocator, &model);
}

pub fn architecture(allocator: std.mem.Allocator) ![]const u8 {
    const views = try buildViews(allocator);
    const model = ArchitectureModel{ .title = "Koko architecture", .flagships = views.flagships };
    return ArchitecturePage.renderAlloc(allocator, &model);
}

pub fn architectureStreaming(ctx: *w.Context) !w.Response {
    const views = try buildViews(ctx.allocator);
    const model = ArchitectureModel{ .title = "Koko architecture", .flagships = views.flagships };
    return ArchitecturePage.streaming(ctx.allocator, model);
}

pub fn legacy(allocator: std.mem.Allocator, title: []const u8, body: []const u8) ![]const u8 {
    const model = LegacyModel{ .title = title, .body = w.web.template.trusted(body) };
    return LegacyPage.renderAlloc(allocator, &model);
}
