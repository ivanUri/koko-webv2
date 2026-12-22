const std = @import("std");
const builtin = @import("builtin");
const w = @import("kokow");

const iterations: usize = 10_000;
const Model = struct { title: []const u8, count: u32 };
const Item = struct { name: []const u8 };
const Group = struct { name: []const u8, items: []const Item };
const NestedModel = struct { groups: []const Group };
const HomeModel = struct { title: []const u8, groups: []const Group };

const model = Model{ .title = "KokoW", .count = 42 };
const nested_items_a = [_]Item{ .{ .name = "one" }, .{ .name = "two" }, .{ .name = "three" } };
const nested_items_b = [_]Item{ .{ .name = "four" }, .{ .name = "five" } };
const nested_groups = [_]Group{ .{ .name = "first", .items = &nested_items_a }, .{ .name = "second", .items = &nested_items_b } };
const nested_model = NestedModel{ .groups = &nested_groups };
const home_model = HomeModel{ .title = "Koko - Native web infrastructure", .groups = &nested_groups };

const SmallPage = w.web.template.Template("<h1>{{ title }}</h1><p>{{ count }}</p>", Model);
const NestedPage = w.web.template.Template("{% for group in groups %}<section><h2>{{ group.name }}</h2>{% for item in group.items %}<span>{{ group.name }}/{{ item.name }}</span>{% endfor %}</section>{% endfor %}", NestedModel);
const HomePage = w.web.template.Template("<main><h1>{{ title }}</h1><div class=\"catalog\">{% for group in groups %}<section id=\"{{ group.name }}\"><h2>{{ group.name }}</h2>{% for item in group.items %}<span class=\"project\">{{ item.name }}</span>{% endfor %}</section>{% endfor %}</div></main>", HomeModel);
const Static = w.web.template.StaticPage("<h1>Static page</h1><p>embedded bytes</p>");
const LargeStatic = w.web.template.StaticPage(@embedFile("docs_content"));
const RenderFn = *const fn (*std.Io.Writer, std.mem.Allocator) anyerror!void;

const CountingAllocator = struct {
    child: std.mem.Allocator,
    alloc_calls: usize = 0,
    alloc_bytes: usize = 0,

    const vtable = std.mem.Allocator.VTable{ .alloc = alloc, .resize = resize, .remap = remap, .free = free };

    fn allocator(self: *CountingAllocator) std.mem.Allocator {
        return .{ .ptr = self, .vtable = &vtable };
    }

    fn reset(self: *CountingAllocator) void {
        self.alloc_calls = 0;
        self.alloc_bytes = 0;
    }

    fn alloc(context: *anyopaque, len: usize, alignment: std.mem.Alignment, ret_addr: usize) ?[*]u8 {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        const result = self.child.rawAlloc(len, alignment, ret_addr);
        if (result != null) {
            self.alloc_calls += 1;
            self.alloc_bytes += len;
        }
        return result;
    }

    fn resize(context: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ret_addr: usize) bool {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        return self.child.rawResize(memory, alignment, new_len, ret_addr);
    }

    fn remap(context: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ret_addr: usize) ?[*]u8 {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        return self.child.rawRemap(memory, alignment, new_len, ret_addr);
    }

    fn free(context: *anyopaque, memory: []u8, alignment: std.mem.Alignment, ret_addr: usize) void {
        const self: *CountingAllocator = @ptrCast(@alignCast(context));
        self.child.rawFree(memory, alignment, ret_addr);
    }
};

fn baseline(writer: *std.Io.Writer, _: std.mem.Allocator) !void {
    try writer.print("<h1>{s}</h1><p>{d}</p>", .{ model.title, model.count });
}

fn smallTemplate(writer: *std.Io.Writer, _: std.mem.Allocator) !void {
    try SmallPage.render(writer, &model);
}

fn nestedTemplate(writer: *std.Io.Writer, _: std.mem.Allocator) !void {
    try NestedPage.render(writer, &nested_model);
}

fn homeDynamic(writer: *std.Io.Writer, _: std.mem.Allocator) !void {
    try HomePage.render(writer, &home_model);
}

fn staticTemplate(writer: *std.Io.Writer, _: std.mem.Allocator) !void {
    try writer.writeAll(Static.response().body);
}

fn largeDocsPage(writer: *std.Io.Writer, _: std.mem.Allocator) !void {
    try writer.writeAll(LargeStatic.response().body);
}

fn smallStreaming(writer: *std.Io.Writer, allocator: std.mem.Allocator) !void {
    var response = try SmallPage.streaming(allocator, model);
    defer response.deinit();
    const stream = response.stream orelse return error.MissingStream;
    try stream.write(stream.context, writer);
}

const Metrics = struct { samples: []u64, bytes: usize, alloc_calls: usize, alloc_bytes: usize };

fn runCase(io: std.Io, allocator: std.mem.Allocator, render: RenderFn) !Metrics {
    const samples = try allocator.alloc(u64, iterations);
    var counter = CountingAllocator{ .child = allocator };
    var bytes: ?usize = null;
    var alloc_calls: usize = 0;
    var alloc_bytes: usize = 0;
    for (samples) |*sample| {
        counter.reset();
        var output = std.Io.Writer.Allocating.init(counter.allocator());
        const started = std.Io.Clock.now(.awake, io).nanoseconds;
        try render(&output.writer, counter.allocator());
        sample.* = @intCast(std.Io.Clock.now(.awake, io).nanoseconds - started);
        const length = output.written().len;
        if (bytes) |expected| {
            if (expected != length) return error.NonDeterministicOutput;
        } else bytes = length;
        alloc_calls += counter.alloc_calls;
        alloc_bytes += counter.alloc_bytes;
        output.deinit();
    }
    return .{ .samples = samples, .bytes = bytes orelse 0, .alloc_calls = alloc_calls, .alloc_bytes = alloc_bytes };
}

fn percentile(values: []u64, fraction: usize) u64 {
    return values[@min(values.len - 1, (values.len * fraction) / 100)];
}

fn printMetrics(name: []const u8, metrics: Metrics, concurrency: usize) void {
    std.mem.sort(u64, metrics.samples, {}, std.sort.asc(u64));
    var total: u64 = 0;
    for (metrics.samples) |value| total += value;
    const rps = if (total == 0) 0 else (metrics.samples.len * std.time.ns_per_s * concurrency) / total;
    std.debug.print("{s}: bytes={d} p50_ns={d} p95_ns={d} p99_ns={d} rps={d} alloc_calls={d} alloc_bytes={d}\n", .{ name, metrics.bytes, percentile(metrics.samples, 50), percentile(metrics.samples, 95), percentile(metrics.samples, 99), rps, metrics.alloc_calls, metrics.alloc_bytes });
}

fn capture(allocator: std.mem.Allocator, render: RenderFn) ![]u8 {
    var output = std.Io.Writer.Allocating.init(allocator);
    try render(&output.writer, allocator);
    return output.toOwnedSlice();
}

const ConcurrentWorker = struct {
    io: std.Io,
    samples: []u64,
    allocator: std.mem.Allocator,
    alloc_calls: usize = 0,
    alloc_bytes: usize = 0,
    failed: bool = false,
};

fn concurrentWorker(worker: *ConcurrentWorker) void {
    var counter = CountingAllocator{ .child = worker.allocator };
    for (worker.samples) |*sample| {
        counter.reset();
        var output = std.Io.Writer.Allocating.init(counter.allocator());
        const started = std.Io.Clock.now(.awake, worker.io).nanoseconds;
        smallTemplate(&output.writer, counter.allocator()) catch {
            worker.failed = true;
            output.deinit();
            return;
        };
        sample.* = @intCast(std.Io.Clock.now(.awake, worker.io).nanoseconds - started);
        worker.alloc_calls += counter.alloc_calls;
        worker.alloc_bytes += counter.alloc_bytes;
        output.deinit();
    }
}

fn runConcurrent(io: std.Io, allocator: std.mem.Allocator, expected_bytes: usize) !Metrics {
    const worker_count = 4;
    const samples = try allocator.alloc(u64, iterations);
    var workers: [worker_count]ConcurrentWorker = undefined;
    var threads: [worker_count]std.Thread = undefined;
    const per_worker = iterations / worker_count;
    for (&workers, 0..) |*worker, index| {
        worker.* = .{ .io = io, .samples = samples[index * per_worker .. (index + 1) * per_worker], .allocator = allocator };
        threads[index] = try std.Thread.spawn(.{}, concurrentWorker, .{worker});
    }
    for (threads) |thread| thread.join();
    var alloc_calls: usize = 0;
    var alloc_bytes: usize = 0;
    for (workers) |worker| {
        if (worker.failed) return error.ConcurrentRenderFailed;
        alloc_calls += worker.alloc_calls;
        alloc_bytes += worker.alloc_bytes;
    }
    return .{ .samples = samples, .bytes = expected_bytes, .alloc_calls = alloc_calls, .alloc_bytes = alloc_bytes };
}

fn measureAndPrint(io: std.Io, allocator: std.mem.Allocator, name: []const u8, render: RenderFn) !void {
    const metrics = try runCase(io, allocator, render);
    defer allocator.free(metrics.samples);
    printMetrics(name, metrics, 1);
}

pub fn main(init: std.process.Init) !void {
    const allocator = std.heap.page_allocator;
    const small_baseline = try capture(allocator, baseline);
    defer allocator.free(small_baseline);
    const small_template = try capture(allocator, smallTemplate);
    defer allocator.free(small_template);
    if (!std.mem.eql(u8, small_baseline, small_template)) return error.OutputMismatch;
    const buffered = try capture(allocator, smallTemplate);
    defer allocator.free(buffered);
    const streamed = try capture(allocator, smallStreaming);
    defer allocator.free(streamed);
    if (!std.mem.eql(u8, buffered, streamed)) return error.StreamOutputMismatch;

    std.debug.print("render benchmark (Zig {s}, {s}/{s}, {d} iterations)\n", .{ builtin.zig_version_string, @tagName(builtin.target.os.tag), @tagName(builtin.target.cpu.arch), iterations });
    try measureAndPrint(init.io, allocator, "small baseline allocPrint", baseline);
    try measureAndPrint(init.io, allocator, "small template direct", smallTemplate);
    try measureAndPrint(init.io, allocator, "static embedded", staticTemplate);
    try measureAndPrint(init.io, allocator, "home dynamic catalog", homeDynamic);
    try measureAndPrint(init.io, allocator, "large docs embedded static", largeDocsPage);
    try measureAndPrint(init.io, allocator, "nested component template", nestedTemplate);
    try measureAndPrint(init.io, allocator, "small streaming", smallStreaming);
    const concurrent = try runConcurrent(init.io, allocator, small_baseline.len);
    defer allocator.free(concurrent.samples);
    printMetrics("small template concurrent x4", concurrent, 4);
}
