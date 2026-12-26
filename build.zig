const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const framework = b.dependency("kokow", .{ .target = target, .optimize = optimize });
    if (!framework.builder.modules.contains("kokow"))
        std.process.fatal("vendor/kokow is empty. Run: git submodule update --init", .{});
    const module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "kokow", .module = framework.module("kokow") }},
    });
    module.addAnonymousImport("site_css", .{ .root_source_file = b.path("frontend/styles/site.css") });
    module.addAnonymousImport("icon_svg", .{ .root_source_file = b.path("frontend/public/icon.svg") });
    module.addAnonymousImport("icon_dark", .{ .root_source_file = b.path("frontend/public/icon-dark-32x32.png") });
    module.addAnonymousImport("icon_light", .{ .root_source_file = b.path("frontend/public/icon-light-32x32.png") });
    module.addAnonymousImport("apple_icon", .{ .root_source_file = b.path("frontend/public/apple-icon.png") });
    module.addAnonymousImport("og_image", .{ .root_source_file = b.path("frontend/public/opengraph.png") });
    module.addAnonymousImport("font_sans", .{ .root_source_file = b.path("frontend/public/fonts/InterVariable.woff2") });
    module.addAnonymousImport("font_mono_legacy", .{ .root_source_file = b.path("frontend/public/fonts/JetBrainsMono-Regular.woff2") });
    module.addAnonymousImport("font_mono", .{ .root_source_file = b.path("frontend/public/fonts/JetBrainsMono-Variable.woff2") });
    module.addAnonymousImport("font_pixel", .{ .root_source_file = b.path("frontend/public/fonts/GeistPixel-Line.woff2") });
    module.addAnonymousImport("site_js", .{ .root_source_file = b.path("frontend/scripts/site.js") });
    const app = b.addExecutable(.{ .name = "koko-web", .root_module = module });
    b.installArtifact(app);
    const run = b.addRunArtifact(app);
    // Development convenience only: the installed binary keeps a fixed port.
    run.addArg("--auto-port");
    run.addPassthruArgs();
    b.step("run", "Run the website").dependOn(&run.step);
    const tests = b.addTest(.{ .root_module = module });
    const run_tests = b.addRunArtifact(tests);
    b.step("test", "Run application tests").dependOn(&run_tests.step);

    const render_bench_module = b.createModule(.{
        .root_source_file = b.path("benchmarks/render.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "kokow", .module = framework.module("kokow") }},
    });
    render_bench_module.addAnonymousImport("docs_content", .{ .root_source_file = b.path("src/presentation/content/docs--methodology.html") });
    const render_bench = b.addExecutable(.{ .name = "koko-web-render-bench", .root_module = render_bench_module });
    const run_render_bench = b.addRunArtifact(render_bench);
    run_render_bench.step.dependOn(&render_bench.step);
    b.step("render-bench", "Compare allocPrint and comptime template rendering").dependOn(&run_render_bench.step);
}
