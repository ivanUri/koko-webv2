const std = @import("std");
const w = @import("kokow");

const Model = struct {
    title: []const u8,
    count: u32,
};

const Page = w.web.template.Template("<h1>{{ title }}</h1><p>{{ count }}</p>", Model);

fn baseline(allocator: std.mem.Allocator, model: Model) ![]u8 {
    return std.fmt.allocPrint(allocator, "<h1>{s}</h1><p>{d}</p>", .{ model.title, model.count });
}

fn percentile(values: []u64, fraction: usize, divisor: usize) u64 {
    const index = @min(values.len - 1, (values.len * fraction) / divisor);
    return values[index];
}

pub fn main(init: std.process.Init) !void {
    const allocator = std.heap.page_allocator;
    const model = Model{ .title = "KokoW", .count = 42 };
    const iterations: usize = 10_000;
    var baseline_samples: [iterations]u64 = undefined;
    var template_samples: [iterations]u64 = undefined;

    var baseline_bytes: usize = 0;
    for (&baseline_samples) |*sample| {
        const started = std.Io.Clock.now(.awake, init.io).nanoseconds;
        const output = try baseline(allocator, model);
        sample.* = @intCast(std.Io.Clock.now(.awake, init.io).nanoseconds - started);
        baseline_bytes = output.len;
        allocator.free(output);
    }

    var template_bytes: usize = 0;
    for (&template_samples) |*sample| {
        const started = std.Io.Clock.now(.awake, init.io).nanoseconds;
        const output = try Page.renderAlloc(allocator, &model);
        sample.* = @intCast(std.Io.Clock.now(.awake, init.io).nanoseconds - started);
        template_bytes = output.len;
        allocator.free(output);
    }

    std.mem.sort(u64, &baseline_samples, {}, std.sort.asc(u64));
    std.mem.sort(u64, &template_samples, {}, std.sort.asc(u64));
    var baseline_total: u64 = 0;
    var template_total: u64 = 0;
    for (baseline_samples) |value| baseline_total += value;
    for (template_samples) |value| template_total += value;
    const ns_per_second: u64 = std.time.ns_per_s;

    std.debug.print(
        "render benchmark (Zig 0.17.1, Windows x64, {d} iterations)\n" ++
            "baseline allocPrint: bytes={d} p50_ns={d} p95_ns={d} p99_ns={d} rps={d}\n" ++
            "template comptime:   bytes={d} p50_ns={d} p95_ns={d} p99_ns={d} rps={d}\n",
        .{
            iterations,
            baseline_bytes,
            percentile(&baseline_samples, 50, 100),
            percentile(&baseline_samples, 95, 100),
            percentile(&baseline_samples, 99, 100),
            (iterations * ns_per_second) / baseline_total,
            template_bytes,
            percentile(&template_samples, 50, 100),
            percentile(&template_samples, 95, 100),
            percentile(&template_samples, 99, 100),
            (iterations * ns_per_second) / template_total,
        },
    );
}
