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
        try out.writer.writeAll("<section class=\"home-hero\"><canvas class=\"hero-wave\" aria-hidden=\"true\"></canvas><div class=\"home-hero-content\"><div class=\"home-hero-inner\"><h1><span class=\"hero-title-line\">The AI-native browser runtime</span><br>built for <span class=\"hero-accent\">agents.</span></h1><p class=\"lead\">Execute, inspect and understand the modern web. Lightweight, CDP-native, MCP-ready — programmable web infrastructure without the Chromium monolith.</p><div class=\"hero-actions\"><a class=\"action\" href=\"/docs\">Get started <span aria-hidden=\"true\">→</span></a><a class=\"action action-outline\" href=\"https://github.com/ivanUri/koko-core\">View on GitHub</a></div></div><div class=\"hero-stats\"><div><div><strong>0.22×</strong> <span>navigation time on local benchmark fixtures.</span></div><small>SPEED</small></div><div><div><strong>CDP</strong> <span>compatible automation API.</span></div><small>PROTOCOL</small></div><div><div><strong>MCP</strong> <span>native agent tools.</span></div><small>AGENTS</small></div><div><div><strong>Zig</strong> <span>low-level runtime control.</span></div><small>ENGINE</small></div></div></div></section>");
        try out.writer.writeAll("<div class=\"catalog-shell\">");
        try renderCatalog(&out.writer, false);
        try out.writer.writeAll("</div>");
        try out.writer.writeAll("<section id=\"features\" class=\"home-section\"><div class=\"split-heading\"><div><div class=\"eyebrow\">// RUNTIME</div><h2>Browser infrastructure<br>for machine execution.</h2><p>Koko treats the browser as a controlled execution runtime — observable, embeddable, and automation-native. Built for AI agents, crawling, and scalable web interaction.</p></div><pre class=\"ascii-display\">      ┌─────────┐\n    ┌─┘  ◉ ◌ ◉  └─┐\n    │  ◌  ◉  ◌  │\n    └─┐  ◉ ◌ ◉  ┌─┘\n      └─────────┘</pre></div><div class=\"feature-grid\"><article><pre>GET /api\n────────►</pre><h3>CDP-Compatible Runtime</h3><p>Connect over Chrome DevTools Protocol, existing CDP clients, or raw WebSocket automation.</p></article><article><pre>┌───────┐\n│ ◉ ◌ ◉ │\n└───────┘</pre><h3>MCP for AI Agents</h3><p>Native tools for goto, markdown, links, evaluate, and semantic tree browsing.</p></article><article><pre>┌─┐  ┌─┐\n│A├─►│B│\n└─┘  └┬┘</pre><h3>Controlled Execution</h3><p>Explicit navigation contracts, timeouts, lifecycle state, and deterministic waits.</p></article><article><pre>╔═══╗\n║ ◈ ║\n╚═══╝</pre><h3>Journey Observability</h3><p>Inspect network, DOM, runtime, and browser signals as a live journey.</p></article><article><pre>│▄ ▄ ▄│\n│█ █ █│\n└─────┘</pre><h3>Deterministic Export</h3><p>Export the page you observed as HTML, Markdown, or JSON for long-running crawls.</p></article><article><pre>   .--.\n  / () \\\n  \\    /\n   '--'</pre><h3>Profiles &amp; Sessions</h3><p>Reuse cookies, headers, storage state, and fingerprint settings across runs.</p></article></div></section>");
        try out.writer.writeAll("<section id=\"how-it-works\" class=\"home-section home-muted\"><div class=\"eyebrow\">// HOW IT WORKS</div><h2>Three steps to<br>programmable browsing.</h2><div class=\"how-grid\"><div class=\"steps\"><article><b>01</b><div><h3>Build the runtime</h3><p>Compile Koko with Zig. One binary, full control over the headless browser engine and CDP server.</p></div></article><article><b>02</b><div><h3>Start CDP server</h3><p>Launch the CDP-compatible server. Agents and SDK clients connect over WebSocket.</p></div></article><article><b>03</b><div><h3>Connect &amp; automate</h3><p>Use the Koko SDK or any CDP client with locators, MCP tools, and extraction APIs.</p></div></article></div><div class=\"code-window\"><div class=\"window-bar\"><i></i><i></i><i></i><span>quickstart.ts</span></div><pre><code><span class=\"code-dim\">1</span> import { Browser } from \"koko-sdk\";\n<span class=\"code-dim\">2</span>\n<span class=\"code-dim\">3</span> const browser = await Browser.connect(\n<span class=\"code-dim\">4</span>   \"http://127.0.0.1:9222\"\n<span class=\"code-dim\">5</span> );\n<span class=\"code-dim\">6</span> const page = await browser.newPage();\n<span class=\"code-dim\">7</span> await page.goto(\"https://example.com\");</code></pre><div class=\"code-status\">● Ready</div></div></div></section>");
        try out.writer.writeAll("<section class=\"home-section\"><div class=\"split-heading\"><div><div class=\"eyebrow\">// ARCHITECTURE</div><h2>Engine internals,<br>explicit layers.</h2><p>Koko separates browser execution into explicit runtime layers — keeping engine internals isolated, protocols modular, and public APIs stable for embeddable automation.</p></div><div class=\"layer-stack\"><div><b>Core Engine</b><span>DOM, parser, V8 bindings, Web APIs</span><em>stable</em></div><div><b>Runtime</b><span>Lifecycle, network, storage, telemetry</span><em>active</em></div><div><b>Protocols</b><span>CDP and MCP implementations</span><em>active</em></div><div><b>Adapters</b><span>CLI and server entry points</span><em>stable</em></div><div><b>Public API</b><span>Koko SDK and CDP surface</span><em>active</em></div></div></div><div class=\"protocol-strip\"><div><strong>CDP</strong><span>Automation</span></div><div><strong>MCP</strong><span>AI agents</span></div><div><strong>SDK</strong><span>TypeScript</span></div></div></section>");
        try out.writer.writeAll("<section id=\"metrics\" class=\"home-section home-muted\"><div class=\"split-heading metrics-heading\"><div><div class=\"eyebrow\">// BENCHMARKS</div><h2>Measured on<br>local fixtures.</h2></div><span class=\"live\">● Local fixtures only</span></div><div class=\"metric-grid\"><div><strong>0.22×</strong><b>Navigation geomean vs Chromium</b><span>Local static fixtures</span></div><div><strong>106ms</strong><b>Cold start (Koko mean)</b><span>Comparable to bundled Chromium</span></div><div><strong>4</strong><b>Fixture pages benchmarked</b><span>DOM-heavy, JS, minimal, mixed</span></div><div><strong>0</strong><b>Benchmark errors</b><span>Three repeats each</span></div></div><div class=\"result-panel\"><span>// Navigation results (mean ms)</span><code>dom-heavy.html&nbsp;&nbsp; <b>19.9ms</b>&nbsp;&nbsp; 72.7ms&nbsp;&nbsp; <em>0.27×</em></code><code>js-compute.html&nbsp; <b>8.1ms</b>&nbsp;&nbsp;&nbsp; 37.9ms&nbsp;&nbsp; <em>0.21×</em></code><code>minimal.html&nbsp;&nbsp;&nbsp;&nbsp; <b>8.1ms</b>&nbsp;&nbsp;&nbsp; 37.9ms&nbsp;&nbsp; <em>0.21×</em></code></div></section>");
        try out.writer.writeAll("<section class=\"home-section\"><div class=\"center-heading\"><div class=\"eyebrow\">// PROTOCOLS &amp; TOOLING</div><h2>Connect agents,<br>scripts, and infra.</h2><p>Koko speaks the protocols automation systems already use — CDP for scripts, MCP for agents, and a first-party SDK for programmatic control.</p></div><div class=\"integration-grid\"><div><pre>┌─┐\n│C│\n└─┘</pre><b>CDP</b><span>Protocol</span></div><div><pre>╔═╗\n║M║\n╚═╝</pre><b>MCP</b><span>Agents</span></div><div><pre>┌▶┐\n└─┘</pre><b>Koko SDK</b><span>Client</span></div><div><pre>[TS]\n[TS]</pre><b>TypeScript</b><span>Language</span></div><div><pre>◈ ◈\n◈ ◈</pre><b>Zig</b><span>Engine</span></div><div><pre>≋ ≋\n≋ ≋</pre><b>V8</b><span>JS runtime</span></div><div><pre>{f}\n---</pre><b>koko-fetch</b><span>CLI</span></div><div><pre>▲\n─</pre><b>Node.js</b><span>Tooling</span></div></div><div class=\"agent-panel\"><div><h3>Agent-oriented extraction</h3><p>Token-efficient page state for LLM workflows — markdown, semantic trees, structured data, and stable backendNodeId handles.</p><a class=\"action\" href=\"/docs\">SDK documentation</a></div><pre><span>// Agent extraction</span>\nconst md = await page.markdown();\nconst tree = await page.semanticTree({\n  format: \"text\",\n  maxDepth: 4\n});</pre></div></section>");
        try out.writer.writeAll("<section class=\"home-section home-muted\"><div class=\"center-heading\"><div class=\"eyebrow\">// ENGINEERING</div><h2>Correctness you can rely on.</h2><p>Reliable automation depends on browser lifecycle behavior. Koko engineers correctness into navigation, realms, and teardown — not as an afterthought.</p></div><div class=\"engineering-grid\"><article><pre>╔═══╗\n║ ◈ ║\n╚═══╝</pre><h3>Realm Isolation</h3><p>Frames, workers, and execution contexts stay isolated.</p></article><article><pre>┌───┐\n│ ✓ │\n└───┘</pre><h3>Navigation Ordering</h3><p>Deterministic lifecycle events for anti-flake scripts.</p></article><article><pre>╭───╮\n│ ★ │\n╰───╯</pre><h3>WindowProxy Semantics</h3><p>Correct proxy behavior across frames and protocols.</p></article><article><pre>[===]\n[===]</pre><h3>Teardown Correctness</h3><p>Clean session close without zombie processes.</p></article><article><pre>◉─◉─◉\n│ │ │</pre><h3>Deterministic Events</h3><p>Predictable event ordering and microtask scheduling.</p></article><article><pre>▪ ▪ ▪\n▪ ▪ ▪</pre><h3>Lifecycle Tests</h3><p>Regression suites for continuous correctness.</p></article></div></section>");
        try out.writer.writeAll("<section id=\"developers\" class=\"home-section\"><div class=\"split-heading developer-heading\"><div><div class=\"eyebrow\">// SDK</div><h2>Koko SDK,<br>automate in code.</h2><p>Connect over CDP, automate pages, and extract agent-friendly state — without pulling in a full Chromium stack.</p><div class=\"developer-list\"><b>Browser automation API <span>Browser, Context, Page, Locator, and wait strategies.</span></b><b>Koko-only agent APIs <span>markdown(), semanticTree(), detectForms(), and backendNodeId handles.</span></b><b>Direct CDP transport <span>Lightweight WebSocket CDP client with no driver stack.</span></b></div></div><div class=\"code-window sdk-window\"><div class=\"window-bar\"><span>Connect</span><span>Agent</span><span>Launch</span></div><pre><code><span class=\"code-dim\">1</span> import { Browser } from \"koko-sdk\";\n<span class=\"code-dim\">2</span>\n<span class=\"code-dim\">3</span> const browser = await Browser.connect(\n<span class=\"code-dim\">4</span>   \"http://127.0.0.1:9222\"\n<span class=\"code-dim\">5</span> );\n<span class=\"code-dim\">6</span> const page = await browser.newPage();</code></pre><div class=\"code-status\">$ npm install koko-sdk</div></div></div></section>");
        try out.writer.writeAll("<section id=\"blog\" class=\"home-section\"><div class=\"section-heading\"><div class=\"eyebrow\">// DEV STORY</div><h2>Notes from the knowledge folder.</h2><p>Real debugging stories, engineering notes, and progress from the Koko project.</p></div><div class=\"home-card-grid three\"><a class=\"home-card\" href=\"/blog\"><span class=\"card-kicker\">RESEARCH</span><h3>Google search investigation journey</h3><p>Evidence-backed browser behavior and the path from symptom to fix.</p><span class=\"card-link\">Read story →</span></a><a class=\"home-card\" href=\"/blog\"><span class=\"card-kicker\">PERFORMANCE</span><h3>Microbench baseline</h3><p>How Koko measures cold start, navigation, and runtime costs.</p><span class=\"card-link\">Read story →</span></a><a class=\"home-card\" href=\"/blog\"><span class=\"card-kicker\">SDK</span><h3>Smoke tests and workflows</h3><p>Making the browser runtime useful from the first local session.</p><span class=\"card-link\">Read story →</span></a></div></section>");
        try out.writer.writeAll("<section class=\"home-cta\"><div><div class=\"eyebrow\">// OPEN SOURCE RUNTIME</div><h2>Build on programmable browser infrastructure.</h2><p>Koko is under active development — focused on automation reliability, lifecycle correctness, and AI-agent integration. Clone the repo and run your first session today.</p><div class=\"hero-actions\"><a class=\"action action-light\" href=\"/docs\">Read the docs →</a><a class=\"action action-dark-outline\" href=\"https://github.com/ivanUri/koko-core\">Star on GitHub</a></div><small>AGPL-3.0 · Zig + TypeScript · CDP + MCP</small></div><pre class=\"cta-art\">      ◇\n   ◇     ◇\n ◇    K    ◇\n   ◇     ◇\n      ◇</pre></section>");
    } else {
        try out.writer.writeAll("<div class=\"ecosystem-hero\"><h1>The Koko ecosystem</h1><p class=\"lead\">Discover the foundations, developer tools, libraries, products and research behind Koko.</p><div class=\"hero-actions\"><a href=\"/architecture\">View architecture →</a></div></div>");
    }
    if (!is_home) try renderCatalog(&out.writer, true);
    return layout(allocator, if (is_home) "Koko — Native web infrastructure" else "Koko ecosystem", out.written());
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
