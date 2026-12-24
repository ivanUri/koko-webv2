//! Documentation navigation and article section anchors.
const w = @import("kokow");

pub const Link = struct { href: w.SafeUrl, label: []const u8 };
pub const Entry = struct {
    path: []const u8,
    href: w.SafeUrl,
    title: []const u8,
    description: []const u8,
    sections: []const Link,
};
pub const Group = struct {
    id: []const u8,
    label: []const u8,
    href: w.SafeUrl,
    entries: []const Entry,
};

pub const groups = blk: {
    @setEvalBranchQuota(100_000);
    break :blk [_]Group{
    .{ .id = "getting-started", .label = "Getting Started", .href = w.SafeUrl.initComptime("#getting-started"), .entries = &.{
        .{ .path = "/docs/quickstart", .href = w.SafeUrl.initComptime("/docs/quickstart"), .title = "Quick start", .description = "Install the SDK, launch or connect to Koko, and automate a page in minutes — no compiler required.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#what-you-need"), .label = "What you need" },
            .{ .href = w.SafeUrl.initComptime("#1-install-the-sdk"), .label = "1. Install the SDK" },
            .{ .href = w.SafeUrl.initComptime("#2-launch-and-automate-recommended"), .label = "2. Launch and automate (recommended)" },
            .{ .href = w.SafeUrl.initComptime("#3-or-connect-to-a-running-server"), .label = "3. Or connect to a running server" },
            .{ .href = w.SafeUrl.initComptime("#4-fetch-a-page-from-the-terminal"), .label = "4. Fetch a page from the terminal" },
            .{ .href = w.SafeUrl.initComptime("#5-ai-agents-in-cursor"), .label = "5. AI agents in Cursor" },
            .{ .href = w.SafeUrl.initComptime("#choose-your-path"), .label = "Choose your path" },
        } },
        .{ .path = "/docs/sdk-quickstart", .href = w.SafeUrl.initComptime("/docs/sdk-quickstart"), .title = "SDK quickstart", .description = "Connect to Koko and automate pages with the TypeScript SDK.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#install"), .label = "Install" },
            .{ .href = w.SafeUrl.initComptime("#launch-koko-from-node"), .label = "Launch Koko from Node" },
            .{ .href = w.SafeUrl.initComptime("#connect-to-an-existing-cdp-server"), .label = "Connect to an existing CDP server" },
            .{ .href = w.SafeUrl.initComptime("#locators-playwright-style"), .label = "Locators (Playwright-style)" },
            .{ .href = w.SafeUrl.initComptime("#koko-only-navigation-wait"), .label = "Koko-only navigation wait" },
            .{ .href = w.SafeUrl.initComptime("#runtime-probes-and-performance-entries"), .label = "Runtime probes and performance entries" },
            .{ .href = w.SafeUrl.initComptime("#next-steps"), .label = "Next steps" },
        } },
        .{ .path = "/docs/agents-mcp", .href = w.SafeUrl.initComptime("/docs/agents-mcp"), .title = "Agents & MCP", .description = "Use Koko as an AI agent browser through MCP in Cursor and other hosts.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#start-the-mcp-server"), .label = "Start the MCP server" },
            .{ .href = w.SafeUrl.initComptime("#typical-agent-loop"), .label = "Typical agent loop" },
            .{ .href = w.SafeUrl.initComptime("#sdk-parity-without-cursor"), .label = "SDK parity without Cursor" },
            .{ .href = w.SafeUrl.initComptime("#when-to-use-mcp-vs-sdk"), .label = "When to use MCP vs SDK" },
            .{ .href = w.SafeUrl.initComptime("#learn-more"), .label = "Learn more" },
        } },
        .{ .path = "/docs/koko-fetch", .href = w.SafeUrl.initComptime("/docs/koko-fetch"), .title = "koko-fetch CLI", .description = "Fetch pages and structured extracts from the terminal without writing automation scripts.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#prerequisites"), .label = "Prerequisites" },
            .{ .href = w.SafeUrl.initComptime("#fetch-html"), .label = "Fetch HTML" },
            .{ .href = w.SafeUrl.initComptime("#structured-extract-json"), .label = "Structured extract (JSON)" },
            .{ .href = w.SafeUrl.initComptime("#environment-variables"), .label = "Environment variables" },
            .{ .href = w.SafeUrl.initComptime("#when-to-use-sdk-instead"), .label = "When to use SDK instead" },
        } },
    } },
    .{ .id = "core-concepts", .label = "Core Concepts", .href = w.SafeUrl.initComptime("#core-concepts"), .entries = &.{
        .{ .path = "/docs/why-not-chromium", .href = w.SafeUrl.initComptime("/docs/why-not-chromium"), .title = "Why not Chromium?", .description = "Why Koko builds a lightweight automation runtime instead of inheriting the full Chromium stack.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#costs-of-the-chromium-model"), .label = "Costs of the Chromium model" },
            .{ .href = w.SafeUrl.initComptime("#what-koko-focuses-on"), .label = "What Koko focuses on" },
            .{ .href = w.SafeUrl.initComptime("#benchmark-evidence"), .label = "Benchmark evidence" },
            .{ .href = w.SafeUrl.initComptime("#trade-offs"), .label = "Trade-offs" },
        } },
        .{ .path = "/docs/architecture", .href = w.SafeUrl.initComptime("/docs/architecture"), .title = "Architecture layers", .description = "How Koko separates engine internals, runtime services, protocols, and public APIs.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#layer-model"), .label = "Layer model" },
            .{ .href = w.SafeUrl.initComptime("#repository-layout"), .label = "Repository layout" },
            .{ .href = w.SafeUrl.initComptime("#core-engine"), .label = "Core engine" },
            .{ .href = w.SafeUrl.initComptime("#runtime-services"), .label = "Runtime services" },
            .{ .href = w.SafeUrl.initComptime("#protocols"), .label = "Protocols" },
            .{ .href = w.SafeUrl.initComptime("#adapters"), .label = "Adapters" },
            .{ .href = w.SafeUrl.initComptime("#sdk"), .label = "SDK" },
        } },
        .{ .path = "/docs/lifecycle", .href = w.SafeUrl.initComptime("/docs/lifecycle"), .title = "Lifecycle correctness", .description = "Navigation ordering, realm isolation, and teardown semantics that make automation reliable.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#what-koko-focuses-on"), .label = "What Koko focuses on" },
            .{ .href = w.SafeUrl.initComptime("#why-it-matters-for-ai-agents"), .label = "Why it matters for AI agents" },
            .{ .href = w.SafeUrl.initComptime("#testing"), .label = "Testing" },
            .{ .href = w.SafeUrl.initComptime("#sdk-interaction"), .label = "SDK interaction" },
            .{ .href = w.SafeUrl.initComptime("#known-gaps"), .label = "Known gaps" },
        } },
        .{ .path = "/docs/multi-session", .href = w.SafeUrl.initComptime("/docs/multi-session"), .title = "Multi-session runtime", .description = "Run isolated browser processes for crawl workers, agent pools, and scalable automation.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#process-model"), .label = "Process model" },
            .{ .href = w.SafeUrl.initComptime("#crawl-worker-pattern"), .label = "Crawl worker pattern" },
            .{ .href = w.SafeUrl.initComptime("#benchmark-architecture"), .label = "Benchmark architecture" },
            .{ .href = w.SafeUrl.initComptime("#when-to-use-multi-session"), .label = "When to use multi-session" },
            .{ .href = w.SafeUrl.initComptime("#session-persistence"), .label = "Session persistence" },
        } },
    } },
    .{ .id = "protocols", .label = "Protocols", .href = w.SafeUrl.initComptime("#protocols"), .entries = &.{
        .{ .path = "/docs/cdp", .href = w.SafeUrl.initComptime("/docs/cdp"), .title = "CDP server", .description = "Chrome DevTools Protocol server for WebSocket automation clients.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#starting-the-server"), .label = "Starting the server" },
            .{ .href = w.SafeUrl.initComptime("#http-discovery"), .label = "HTTP discovery" },
            .{ .href = w.SafeUrl.initComptime("#websocket-session"), .label = "WebSocket session" },
            .{ .href = w.SafeUrl.initComptime("#flattened-target-tracking"), .label = "Flattened target tracking" },
            .{ .href = w.SafeUrl.initComptime("#standard-domains"), .label = "Standard domains" },
            .{ .href = w.SafeUrl.initComptime("#koko-specific-domain"), .label = "Koko-specific domain" },
            .{ .href = w.SafeUrl.initComptime("#third-party-clients"), .label = "Third-party clients" },
            .{ .href = w.SafeUrl.initComptime("#lifecycle-and-instrumentation"), .label = "Lifecycle and instrumentation" },
        } },
        .{ .path = "/docs/serve", .href = w.SafeUrl.initComptime("/docs/serve"), .title = "Run CDP server", .description = "Launch Koko as a long-lived Chrome DevTools Protocol server.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#start-the-server"), .label = "Start the server" },
            .{ .href = w.SafeUrl.initComptime("#discovery-endpoints"), .label = "Discovery endpoints" },
            .{ .href = w.SafeUrl.initComptime("#connect-clients"), .label = "Connect clients" },
            .{ .href = w.SafeUrl.initComptime("#profiles-and-cookies"), .label = "Profiles and cookies" },
        } },
        .{ .path = "/docs/mcp", .href = w.SafeUrl.initComptime("/docs/mcp"), .title = "MCP tools", .description = "Model Context Protocol integration for AI agents in Cursor and other MCP hosts.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#launch-mcp-server"), .label = "Launch MCP server" },
            .{ .href = w.SafeUrl.initComptime("#tool-semantics"), .label = "Tool semantics" },
            .{ .href = w.SafeUrl.initComptime("#init-scripts"), .label = "Init scripts" },
            .{ .href = w.SafeUrl.initComptime("#sdk-parity"), .label = "SDK parity" },
            .{ .href = w.SafeUrl.initComptime("#when-to-use-mcp-vs-sdk"), .label = "When to use MCP vs SDK" },
            .{ .href = w.SafeUrl.initComptime("#implementation"), .label = "Implementation" },
        } },
        .{ .path = "/docs/lp-domain", .href = w.SafeUrl.initComptime("/docs/lp-domain"), .title = "LP CDP domain", .description = "Koko's custom CDP namespace for AI extraction and stable backend-node actions.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#extraction-apis"), .label = "Extraction APIs" },
            .{ .href = w.SafeUrl.initComptime("#node-actions"), .label = "Node actions" },
            .{ .href = w.SafeUrl.initComptime("#agent-workflow-example"), .label = "Agent workflow example" },
            .{ .href = w.SafeUrl.initComptime("#navigation-wait"), .label = "Navigation wait" },
            .{ .href = w.SafeUrl.initComptime("#known-limitations"), .label = "Known limitations" },
        } },
        .{ .path = "/docs/profiles", .href = w.SafeUrl.initComptime("/docs/profiles"), .title = "Profiles & fingerprints", .description = "Browser profiles for consistent UA, Sec-CH-UA, canvas, WebGL, fonts, and cookies.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#profile-location"), .label = "Profile location" },
            .{ .href = w.SafeUrl.initComptime("#profile-structure"), .label = "Profile structure" },
            .{ .href = w.SafeUrl.initComptime("#launch-with-profile"), .label = "Launch with profile" },
            .{ .href = w.SafeUrl.initComptime("#cookie-persistence"), .label = "Cookie persistence" },
            .{ .href = w.SafeUrl.initComptime("#fingerprint-probes"), .label = "Fingerprint probes" },
            .{ .href = w.SafeUrl.initComptime("#google-search-policy"), .label = "Google Search policy" },
        } },
    } },
    .{ .id = "sdk-reference", .label = "SDK Reference", .href = w.SafeUrl.initComptime("#sdk-reference"), .entries = &.{
        .{ .path = "/docs/browser-connect", .href = w.SafeUrl.initComptime("/docs/browser-connect"), .title = "Browser.connect()", .description = "Attach to a running CDP server or launch Koko with Browser.launch().", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#browser-connect"), .label = "Browser.connect()" },
            .{ .href = w.SafeUrl.initComptime("#browser-launch"), .label = "Browser.launch()" },
            .{ .href = w.SafeUrl.initComptime("#contexts"), .label = "Contexts" },
            .{ .href = w.SafeUrl.initComptime("#crawl-worker"), .label = "Crawl worker" },
            .{ .href = w.SafeUrl.initComptime("#performance-notes"), .label = "Performance notes" },
        } },
        .{ .path = "/docs/page-locators", .href = w.SafeUrl.initComptime("/docs/page-locators"), .title = "Page & Locators", .description = "Playwright-style page methods, locators, and wait strategies.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#navigation"), .label = "Navigation" },
            .{ .href = w.SafeUrl.initComptime("#locators"), .label = "Locators" },
            .{ .href = w.SafeUrl.initComptime("#locator-actions"), .label = "Locator actions" },
            .{ .href = w.SafeUrl.initComptime("#selector-shortcuts"), .label = "Selector shortcuts" },
            .{ .href = w.SafeUrl.initComptime("#wait-strategies"), .label = "Wait strategies" },
            .{ .href = w.SafeUrl.initComptime("#page-utilities"), .label = "Page utilities" },
        } },
        .{ .path = "/docs/agent-apis", .href = w.SafeUrl.initComptime("/docs/agent-apis"), .title = "Agent extraction APIs", .description = "Token-efficient extraction, semantic trees, NodeHandle, and Google SERP workflows.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#token-efficient-extraction"), .label = "Token-efficient extraction" },
            .{ .href = w.SafeUrl.initComptime("#nodehandle-stable-backend-nodes"), .label = "NodeHandle (stable backend nodes)" },
            .{ .href = w.SafeUrl.initComptime("#nodehandle-actions"), .label = "NodeHandle actions" },
            .{ .href = w.SafeUrl.initComptime("#google-serp-workflow"), .label = "Google SERP workflow" },
            .{ .href = w.SafeUrl.initComptime("#session-persistence"), .label = "Session persistence" },
            .{ .href = w.SafeUrl.initComptime("#javascript-dialogs"), .label = "JavaScript dialogs" },
            .{ .href = w.SafeUrl.initComptime("#crawl-extract"), .label = "Crawl extract" },
        } },
        .{ .path = "/docs/playwright-migration", .href = w.SafeUrl.initComptime("/docs/playwright-migration"), .title = "Playwright migration", .description = "API mapping from Playwright to Koko SDK and known gaps.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#connection"), .label = "Connection" },
            .{ .href = w.SafeUrl.initComptime("#core-api-map"), .label = "Core API map" },
            .{ .href = w.SafeUrl.initComptime("#koko-only-additions"), .label = "Koko-only additions" },
            .{ .href = w.SafeUrl.initComptime("#not-in-sdk-use-cdp-or-mcp"), .label = "Not in SDK (use CDP or MCP)" },
            .{ .href = w.SafeUrl.initComptime("#migration-checklist"), .label = "Migration checklist" },
        } },
    } },
    .{ .id = "benchmarks", .label = "Benchmarks", .href = w.SafeUrl.initComptime("#benchmarks"), .entries = &.{
        .{ .path = "/docs/microbench", .href = w.SafeUrl.initComptime("/docs/microbench"), .title = "Microbench (local fixtures)", .description = "Koko vs Playwright Chromium on startup, navigation, and JS workloads.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#executive-summary"), .label = "Executive summary" },
            .{ .href = w.SafeUrl.initComptime("#cold-start"), .label = "Cold start" },
            .{ .href = w.SafeUrl.initComptime("#static-page-navigation"), .label = "Static page navigation" },
            .{ .href = w.SafeUrl.initComptime("#in-page-js-workloads"), .label = "In-page JS workloads" },
            .{ .href = w.SafeUrl.initComptime("#takeaway"), .label = "Takeaway" },
        } },
        .{ .path = "/docs/crawl-wikipedia", .href = w.SafeUrl.initComptime("/docs/crawl-wikipedia"), .title = "Wikipedia crawl", .description = "Real-world crawl benchmark: 100 Wikipedia articles at concurrency 8.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#what-this-measures"), .label = "What this measures" },
            .{ .href = w.SafeUrl.initComptime("#architecture-note"), .label = "Architecture note" },
            .{ .href = w.SafeUrl.initComptime("#scalability-comparison"), .label = "Scalability comparison" },
            .{ .href = w.SafeUrl.initComptime("#cost-density-takeaways"), .label = "Cost & density takeaways" },
            .{ .href = w.SafeUrl.initComptime("#limitations"), .label = "Limitations" },
        } },
        .{ .path = "/docs/reproduce", .href = w.SafeUrl.initComptime("/docs/reproduce"), .title = "Reproduce locally", .description = "Commands to run Koko benchmarks on your machine.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#prerequisites"), .label = "Prerequisites" },
            .{ .href = w.SafeUrl.initComptime("#microbench-local-fixtures"), .label = "Microbench (local fixtures)" },
            .{ .href = w.SafeUrl.initComptime("#wikipedia-crawl"), .label = "Wikipedia crawl" },
            .{ .href = w.SafeUrl.initComptime("#density-sweep"), .label = "Density sweep" },
            .{ .href = w.SafeUrl.initComptime("#google-agent-compare"), .label = "Google agent compare" },
            .{ .href = w.SafeUrl.initComptime("#full-suite"), .label = "Full suite" },
            .{ .href = w.SafeUrl.initComptime("#fixtures"), .label = "Fixtures" },
            .{ .href = w.SafeUrl.initComptime("#historical-reports"), .label = "Historical reports" },
        } },
        .{ .path = "/docs/methodology", .href = w.SafeUrl.initComptime("/docs/methodology"), .title = "Methodology & limitations", .description = "How benchmarks are run, what they measure, and what they do not.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#microbench-methodology"), .label = "Microbench methodology" },
            .{ .href = w.SafeUrl.initComptime("#crawl-methodology"), .label = "Crawl methodology" },
            .{ .href = w.SafeUrl.initComptime("#limitations"), .label = "Limitations" },
            .{ .href = w.SafeUrl.initComptime("#interpreting-ratios"), .label = "Interpreting ratios" },
            .{ .href = w.SafeUrl.initComptime("#cost-model"), .label = "Cost model" },
        } },
    } },
    .{ .id = "development", .label = "Development", .href = w.SafeUrl.initComptime("#development"), .entries = &.{
        .{ .path = "/docs/requirements", .href = w.SafeUrl.initComptime("/docs/requirements"), .title = "Requirements (Zig, V8)", .description = "Toolchain and system dependencies for building Koko.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#required"), .label = "Required" },
            .{ .href = w.SafeUrl.initComptime("#optional-benchmarks"), .label = "Optional (benchmarks)" },
            .{ .href = w.SafeUrl.initComptime("#platform-notes"), .label = "Platform notes" },
            .{ .href = w.SafeUrl.initComptime("#verify-installation"), .label = "Verify installation" },
        } },
        .{ .path = "/docs/build", .href = w.SafeUrl.initComptime("/docs/build"), .title = "Build from source", .description = "Compile the Koko browser runtime with Zig — for engine contributors, not everyday SDK users.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#prerequisites"), .label = "Prerequisites" },
            .{ .href = w.SafeUrl.initComptime("#clone-and-build"), .label = "Clone and build" },
            .{ .href = w.SafeUrl.initComptime("#verify"), .label = "Verify" },
            .{ .href = w.SafeUrl.initComptime("#build-the-sdk"), .label = "Build the SDK" },
            .{ .href = w.SafeUrl.initComptime("#common-issues"), .label = "Common issues" },
        } },
        .{ .path = "/docs/code-check", .href = w.SafeUrl.initComptime("/docs/code-check"), .title = "code-check tests", .description = "Lifecycle tests, fingerprint suite, and site integration scripts.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#directory-layout"), .label = "Directory layout" },
            .{ .href = w.SafeUrl.initComptime("#lifecycle-tests"), .label = "Lifecycle tests" },
            .{ .href = w.SafeUrl.initComptime("#fingerprint-suite"), .label = "Fingerprint suite" },
            .{ .href = w.SafeUrl.initComptime("#site-integrations"), .label = "Site integrations" },
            .{ .href = w.SafeUrl.initComptime("#local-fixtures"), .label = "Local fixtures" },
            .{ .href = w.SafeUrl.initComptime("#benchmarks"), .label = "Benchmarks" },
        } },
        .{ .path = "/docs/cdp-probes", .href = w.SafeUrl.initComptime("/docs/cdp-probes"), .title = "CDP probes", .description = "Profile smoke probes and CDP debugging scripts with timeout budgets.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#profile-cdp-smoke"), .label = "Profile CDP smoke" },
            .{ .href = w.SafeUrl.initComptime("#probe-timeout-rule"), .label = "Probe timeout rule" },
            .{ .href = w.SafeUrl.initComptime("#manual-cdp-inspection"), .label = "Manual CDP inspection" },
            .{ .href = w.SafeUrl.initComptime("#google-offline-fixtures"), .label = "Google offline fixtures" },
            .{ .href = w.SafeUrl.initComptime("#connect-with-playwright-cdp"), .label = "Connect with Playwright CDP" },
            .{ .href = w.SafeUrl.initComptime("#when-probes-hang"), .label = "When probes hang" },
        } },
        .{ .path = "/docs/contributing", .href = w.SafeUrl.initComptime("/docs/contributing"), .title = "Contributing", .description = "How to contribute to Koko, knowledge notes, and licensing.", .sections = &.{
            .{ .href = w.SafeUrl.initComptime("#getting-started"), .label = "Getting started" },
            .{ .href = w.SafeUrl.initComptime("#development-priorities"), .label = "Development priorities" },
            .{ .href = w.SafeUrl.initComptime("#knowledge-notes"), .label = "Knowledge notes" },
            .{ .href = w.SafeUrl.initComptime("#sdk-changes"), .label = "SDK changes" },
            .{ .href = w.SafeUrl.initComptime("#benchmarks"), .label = "Benchmarks" },
            .{ .href = w.SafeUrl.initComptime("#license"), .label = "License" },
            .{ .href = w.SafeUrl.initComptime("#security"), .label = "Security" },
        } },
    } },
    };
};

pub const entry_count = blk: {
    var count: usize = 0;
    for (groups) |group| count += group.entries.len;
    break :blk count;
};

// Existing article URLs remain canonical. Ownership is independent of topic
// grouping, so a project sidebar never includes another repository's articles.
pub const Owner = enum { core, sdk };

pub fn owner(path: []const u8) Owner {
    const std = @import("std");
    for ([_][]const u8{
        "/docs/quickstart", "/docs/sdk-quickstart", "/docs/browser-connect",
        "/docs/page-locators", "/docs/agent-apis", "/docs/playwright-migration",
    }) |sdk_path| {
        if (std.mem.eql(u8, path, sdk_path)) return .sdk;
    }
    return .core;
}

pub fn ownerCount(project: Owner) usize {
    var count: usize = 0;
    for (groups) |group| {
        for (group.entries) |entry| {
            if (owner(entry.path) == project) count += 1;
        }
    }
    return count;
}
