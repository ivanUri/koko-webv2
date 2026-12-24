const std = @import("std");
const w = @import("kokow");
const registry = @import("docs_registry.zig");

const EntryView = struct {
    href: w.SafeUrl,
    title: []const u8,
    description: []const u8,
    current: []const u8,
};
const GroupView = struct {
    id: []const u8,
    label: []const u8,
    entries: []const EntryView,
};
const Model = struct {
    seo_head: w.TrustedHtml,
    body: w.TrustedHtml,
    overview: bool,
    detail: bool,
    overview_current: []const u8,
    title: []const u8,
    groups: []const GroupView,
    toc: []const registry.Link,
};

const Page = w.web.template.Layout(@embedFile("templates/layout.html"), @embedFile("templates/docs.html"), Model);

const overview_toc = blk: {
    @setEvalBranchQuota(20_000);
    var links: [registry.groups.len + 1]registry.Link = undefined;
    links[0] = .{ .href = w.SafeUrl.initComptime("#docs-overview"), .label = "Overview" };
    for (registry.groups, 0..) |group, i| links[i + 1] = .{ .href = group.href, .label = group.label };
    break :blk links;
};

pub fn render(allocator: std.mem.Allocator, path: []const u8, body: []const u8, seo_head: w.TrustedHtml) ![]const u8 {
    const overview = std.mem.eql(u8, path, "/docs");
    var title: []const u8 = "Overview";
    var toc: []const registry.Link = &overview_toc;
    var found = overview;
    var entries: [registry.entry_count]EntryView = undefined;
    var groups: [registry.groups.len]GroupView = undefined;
    var offset: usize = 0;
    for (registry.groups, 0..) |group, group_index| {
        const start = offset;
        for (group.entries) |entry| {
            const current = std.mem.eql(u8, path, entry.path);
            if (current) {
                found = true;
                title = entry.title;
                toc = entry.sections;
            }
            entries[offset] = .{
                .href = entry.href,
                .title = entry.title,
                .description = entry.description,
                .current = if (current) "page" else "false",
            };
            offset += 1;
        }
        groups[group_index] = .{ .id = group.id, .label = group.label, .entries = entries[start..offset] };
    }
    if (!found) return error.UnknownDocumentationPage;
    const model = Model{
        .seo_head = seo_head,
        .body = w.web.template.trusted(body),
        .overview = overview,
        .detail = !overview,
        .overview_current = if (overview) "page" else "false",
        .title = title,
        .groups = &groups,
        .toc = toc,
    };
    return Page.renderAlloc(allocator, &model);
}
