// End-to-end technical SEO release gate: launches the real Zig server in both
// modes. No browser, third-party parser, network crawl or production credentials.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { readFile } from "node:fs/promises";
import { setTimeout as sleep } from "node:timers/promises";

const canonicalOrigin = "https://kokoio.com";
const manifest = JSON.parse(await readFile("migration/route-manifest.json", "utf8"));
const existingProjects = [
    "core", "web-framework", "storage", "idl", "sdk", "observatory",
    "websocket", "mcp", "markdown", "v8", "watch", "captcha",
].map(slug => `/projects/${slug}`);
const coreAlias = "/projects/core";
const activeTopics = ["ecosystem", "core", "web-framework", "storage", "idl", "tools"].map(slug => `/blog/category/${slug}`);
const emptyTopics = new Set(["tools", "kokow", "bug-stories", "captcha-detection", "fingerprint", "performance", "sdk", "browser-engine", "automation", "research", "dev-story"].map(slug => `/blog/category/${slug}`));
const benchmarkCatalog = JSON.parse(await readFile("benchmarks/catalog.json", "utf8"));
const benchmarkRuns = JSON.parse(await readFile("benchmarks/runs.json", "utf8")).runs;
for (const project of benchmarkCatalog) {
    if (!benchmarkRuns.some(run => run.project === project.slug)) emptyTopics.add("/benchmarks/" + project.slug);
}
const articlePaths = new Set(manifest.routes.filter(path => /^\/blog\/(?!category\/)[^/]+$/.test(path)));
const practicalArticlePaths = new Set([
    "/blog/kokoio-platform-architecture",
    "/blog/koko-core-stable-execution-boundary",
    "/blog/kokow-native-web-platform-boundaries",
    "/blog/kokob-versioned-storage-platform-boundary",
    "/blog/koko-idl-contracts-without-runtime-coupling",
    "/blog/koko-core-session-isolation-lifecycle",
    "/blog/koko-core-agent-extraction-contracts",
    "/blog/koko-core-cdp-mcp-transport-boundaries",
    "/blog/koko-idl-semantic-validation",
    "/blog/koko-idl-generated-artifacts-versioning",
]);
const executable = process.env.KOKO_WEB_BINARY || (process.platform === "win32" ? "zig-out/bin/koko-web.exe" : "zig-out/bin/koko-web");
const warnings = new Set();

function decode(value) {
    return value.replace(/&(#x[0-9a-f]+|#\d+|amp|quot|apos|lt|gt|nbsp);/gi, (entity, name) => {
        const named = { amp: "&", quot: '"', apos: "'", lt: "<", gt: ">", nbsp: " " };
        if (name[0] !== "#") return named[name.toLowerCase()] || entity;
        const cp = name[1].toLowerCase() === "x" ? Number.parseInt(name.slice(2), 16) : Number.parseInt(name.slice(1), 10);
        return cp >= 0 && cp <= 0x10ffff ? String.fromCodePoint(cp) : entity;
    });
}

function attrs(tag) {
    const fields = new Map();
    // Restrict the parser to individual server-generated tags. Do not use it
    // as a general-purpose or security-sensitive HTML sanitizer.
    const source = tag.replace(/^<\/?[\w:-]+\b/i, "");
    for (const match of source.matchAll(/([\w:-]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=`<>]+)))?/g)) {
        fields.set(match[1].toLowerCase(), decode(match[2] ?? match[3] ?? match[4] ?? ""));
    }
    return fields;
}

function tags(html, name) {
    return [...html.matchAll(new RegExp(`<${name}\\b[^>]*>`, "gi"))].map(match => attrs(match[0]));
}

function only(values, context) {
    assert.equal(values.length, 1, `${context}: expected exactly one value, got ${values.length}`);
    assert.ok(values[0]?.trim(), `${context}: missing/empty value`);
    return values[0];
}

function meta(head, name, context) {
    return only(tags(head, "meta").filter(tag => (tag.get("name") || tag.get("property") || "").toLowerCase() === name).map(tag => tag.get("content")), `${context}: ${name}`);
}

function containsNoindex(value) {
    return /(?:^|[\s,:])noindex(?:$|[\s,])/.test((value || "").toLowerCase());
}

function xmlValues(xml, name) {
    return [...xml.matchAll(new RegExp(`<${name}\\b[^>]*>([\\s\\S]*?)<\\/${name}\\s*>`, "gi"))].map(match => decode(match[1].trim()));
}

function listSchema(value, result = []) {
    if (Array.isArray(value)) {
        for (const node of value) listSchema(node, result);
    } else if (value && typeof value === "object") {
        result.push(value);
        if (value["@graph"]) listSchema(value["@graph"], result);
    }
    return result;
}

function hasType(node, type) {
    return node["@type"] === type || (Array.isArray(node["@type"]) && node["@type"].includes(type));
}

function checkHead(html, response, path, production, titleSeen, articleDates) {
    const context = `${production ? "production" : "preview"} ${path}`;
    const head = only([...html.matchAll(/<head\b[^>]*>([\s\S]*?)<\/head>/gi)].map(match => match[1]), context + " head");
    const title = decode(only([...head.matchAll(/<title\b[^>]*>([\s\S]*?)<\/title>/gi)].map(match => match[1]), context + " title"));
    assert.ok(!titleSeen.has(title), `${context}: duplicate title with ${titleSeen.get(title)} (${title})`);
    titleSeen.set(title, path);

    const description = meta(head, "description", context);
    assert.ok(description.trim().length > 0, context + ": blank description");

    const canonical = only(tags(head, "link").filter(tag => /(?:^|\s)canonical(?:\s|$)/i.test(tag.get("rel") || "")).map(tag => tag.get("href")), context + " canonical");
    assert.equal(canonical, canonicalOrigin + path, context + " self-canonical");
    assert.ok(meta(head, "og:type", context), context + " OG type");
    assert.ok(meta(head, "og:title", context), context + " OG title");
    assert.ok(meta(head, "og:description", context), context + " OG description");
    assert.equal(meta(head, "og:url", context), canonical, context + " OG URL");
    assert.equal(new URL(meta(head, "og:image", context)).origin, canonicalOrigin, context + " OG image origin");

    assert.ok(meta(head, "twitter:card", context), context + " Twitter card");
    assert.ok(meta(head, "twitter:title", context), context + " Twitter title");
    assert.ok(meta(head, "twitter:description", context), context + " Twitter description");
    assert.equal(new URL(meta(head, "twitter:image", context)).origin, canonicalOrigin, context + " Twitter image origin");

    const shouldNoindex = !production || emptyTopics.has(path);
    const robots = meta(head, "robots", context);
    assert.equal(containsNoindex(robots), shouldNoindex, context + " HTML noindex policy");
    assert.equal(containsNoindex(response.headers.get("x-robots-tag")), shouldNoindex, context + " HTTP noindex policy");

    const csp = response.headers.get("content-security-policy") || "";
    assert.match(csp, /(?:^|; )connect-src 'self'(?:\s[^;]+)?(?:;|$)/, context + " same-origin discovery fetch");
    assert.match(csp, /(?:^|; )default-src 'none'(?:;|$)/, context + " restrictive CSP");
    assert.equal(Boolean(response.headers.get("link")?.includes('rel="ard"')), production && !shouldNoindex, context + " ARD discovery link");

    const schema = [];
    for (const match of head.matchAll(/<script\b([^>]*?)>([\s\S]*?)<\/script>/gi)) {
        if (attrs("<script" + match[1] + ">").get("type") !== "application/ld+json") continue;
        let parsed;
        try {
            parsed = JSON.parse(match[2]);
        } catch (error) {
            assert.fail(context + ": malformed JSON-LD: " + error.message);
        }
        listSchema(parsed, schema);
    }
    assert.ok(schema.some(node => node["@type"]), context + ": missing structured data");
    if (articlePaths.has(path)) {
        assert.equal(meta(head, "og:type", context), "article", context + " OG article type");
        const article = schema.find(node => ["Article", "BlogPosting", "NewsArticle"].some(type => hasType(node, type)));
        assert.ok(article, context + ": missing article structured data");
        assert.ok(article.datePublished && Number.isFinite(Date.parse(article.datePublished)), context + ": invalid article publication date");
        articleDates.set(path, Date.parse(article.datePublished));
    }

    // Report legacy editorial issues without weakening the technical gate.
    // Some imported Markdown pages already contain their own H1 in addition
    // to the legacy wrapper heading; neither changes page route/indexability.
    const headings = [...html.matchAll(/<h1\b[^>]*>/gi)].length;
    if (production && headings !== 1) warnings.add(`${path}: ${headings} H1 elements (content consistency review)`);
    return {canonical, shouldNoindex};
}

async function fetchText(origin, path, init = {}) {
    const response = await fetch(origin + path, {
        redirect: "manual",
        signal: AbortSignal.timeout(10000),
        ...init,
    });
    return { response, text: await response.text() };
}

function checkKnownLinks(html, path, registered) {
    for (const tag of tags(html, "a")) {
        const href = tag.get("href");
        if (!href || href.startsWith("#")) continue;
        try {
            const target = new URL(href, canonicalOrigin + path);
            if (target.origin !== canonicalOrigin) continue;
            const destination = target.pathname.replace(/\/+$/, "") || "/";
            if (registered.has(destination) || /^\/(assets|fonts)\//.test(destination) || /^\/(favicon|icon[-.]|apple-icon|opengraph-image)/.test(destination)) continue;
            warnings.add(`${path}: internal link not in release route registry: ${destination}`);
        } catch {
            warnings.add(`${path}: malformed link: ${href}`);
        }
    }
}

async function waitReady(server, origin, port, startError, output) {
    for (let attempt = 0; attempt < 200; attempt++) {
        if (startError.error) throw startError.error;
        if (server.exitCode !== null || server.signalCode !== null) {
            throw new Error(`server ${port} exited before readiness (exit=${server.exitCode}, signal=${server.signalCode}):\n${output.value}`);
        }
        // Wait for this server's own announcement, so that another process on the
        // port is never the thing under test.
        if (output.value.includes(origin)) {
            try {
                const response = await fetch(origin + "/health", { signal: AbortSignal.timeout(1000) });
                if (response.ok) return;
            } catch {}
        }
        await sleep(100);
    }
    throw new Error(`server ${port} readiness timeout:\n${output.value}`);
}

async function run(production, port) {
    const label = production ? "production" : "preview";
    const origin = `http://127.0.0.1:${port}`;
    const argv = [String(port), ...(production ? [] : ["--preview"])];
    const server = spawn(executable, argv, { stdio: ["ignore", "pipe", "pipe"] });
    const startError = {};
    server.on("error", error => { startError.error = error; });
    const output = { value: "" };
    for (const stream of [server.stdout, server.stderr]) {
        stream.on("data", chunk => { output.value = (output.value + chunk.toString()).slice(-8000); });
    }
    try {
        await waitReady(server, origin, port, startError, output);
        const api = await fetchText(origin, "/api/v1/projects");
        assert.equal(api.response.status, 200, label + " projects API");
        assert.ok(containsNoindex(api.response.headers.get("x-robots-tag")), label + " API noindex");
        const apiProjects = JSON.parse(api.text);
        assert.ok(Array.isArray(apiProjects), label + " project API payload");
        const dynamicProjectPaths = apiProjects.map(item => {
            assert.ok(typeof item.slug === "string" && /^[a-z0-9-]+$/.test(item.slug), label + " invalid project slug");
            return "/projects/" + item.slug;
        });
        for (const path of existingProjects) assert.ok(dynamicProjectPaths.includes(path), label + " lost project registry path: " + path);

        const paths = [...new Set([...manifest.routes, ...activeTopics, ...existingProjects, ...benchmarkCatalog.map(p => "/benchmarks/" + p.slug), "/benchmarks/methodology", ...dynamicProjectPaths, "/docs/projects/core", "/docs/projects/sdk"])].filter(path => path !== coreAlias).sort();
        const expected = new Set(paths);
        const indexed = new Set(paths.filter(path => !emptyTopics.has(path)));
        const registered = new Set([...paths, coreAlias, "/api/v1/projects", "/health", "/sitemap.xml", "/robots.txt", "/feed.xml", "/llms.txt", "/opengraph-image"]);
        const titleSeen = new Map();
        const articleDates = new Map();

        for (const path of paths) {
            const { response, text } = await fetchText(origin, path);
            assert.equal(response.status, 200, `${label} ${path}: HTML status`);
            assert.match(response.headers.get("content-type") || "", /text\/html/i, `${label} ${path}: HTML content type`);
            checkHead(text, response, path, production, titleSeen, articleDates);
            if (practicalArticlePaths.has(path)) {
                for (const marker of [
                    'class="article-answer"',
                    'class="article-takeaways"',
                    'class="article-flow"',
                    'class="article-checklist"',
                    'class="article-faq"',
                ]) assert.match(text, new RegExp(marker), `${label} ${path}: missing practical article block ${marker}`);
                assert.match(text, /class="article-output"|class="language-(?:zig|typescript|webidl|shell|text)"/, `${label} ${path}: missing executable or architecture example`);
            }
            if (production) checkKnownLinks(text, path, registered);
        }

        for (const path of [coreAlias, coreAlias + "/"]) {
            const alias = await fetchText(origin, path);
            assert.equal(alias.response.status, 308, label + " Core alias redirect");
            assert.equal(alias.response.headers.get("location"), "/core", label + " Core canonical destination");
        }
        for (const project of apiProjects.filter(p => !["core", "sdk"].includes(p.slug))) {
            const source = await fetchText(origin, "/docs/projects/" + project.slug);
            assert.equal(source.response.status, 302, label + " repository docs redirect");
            assert.equal(source.response.headers.get("location"), project.repository, label + " trusted repository docs URL");
            assert.ok(containsNoindex(source.response.headers.get("x-robots-tag")));
        }
        const sitemap = await fetchText(origin, "/sitemap.xml");
        assert.equal(sitemap.response.status, 200, label + " sitemap");
        assert.match(sitemap.response.headers.get("content-type") || "", /xml/i, label + " sitemap MIME type");
        const locations = xmlValues(sitemap.text, "loc");
        assert.equal(new Set(locations).size, locations.length, label + " duplicate sitemap locations");
        assert.deepEqual(new Set(locations), production ? new Set([...indexed].map(path => canonicalOrigin + path)) : new Set(), label + " sitemap must exactly match indexable canonical routes");
        const sitemapHead = await fetchText(origin, "/sitemap.xml", { method: "HEAD" });
        assert.equal(sitemapHead.response.status, 200, label + " sitemap HEAD");
        assert.equal(sitemapHead.text, "", label + " sitemap HEAD must not return body");
        const sitemapEtag = sitemap.response.headers.get("etag");
        assert.ok(sitemapEtag, label + " sitemap ETag");
        const sitemapConditional = await fetchText(origin, "/sitemap.xml", { headers: { "if-none-match": sitemapEtag } });
        assert.equal(sitemapConditional.response.status, 304, label + " conditional sitemap GET");
        assert.equal(sitemapConditional.text, "", label + " conditional sitemap no body");
        for (const location of locations) assert.ok(expected.has(new URL(location).pathname), label + " unknown sitemap path");

        const robots = await fetchText(origin, "/robots.txt");
        assert.equal(robots.response.status, 200, label + " robots status");
        assert.match(robots.text, /^User-agent:\s*\*\s*$/mi, label + " robots user agent");
        assert.doesNotMatch(robots.text, /^Disallow:\s*\/\s*$/mi, label + " robots must allow crawlers to see HTML noindex directives");
        if (production) {
            assert.match(robots.text, /^Sitemap:\s*https:\/\/kokoio\.com\/sitemap\.xml\s*$/mi, label + " robots sitemap");
        } else {
            assert.doesNotMatch(robots.text, /^Sitemap:/mi, label + " preview must not advertise production sitemap");
        }

        const llms = await fetchText(origin, "/llms.txt");
        assert.equal(llms.response.status, 200, label + " llms status");
        assert.match(llms.response.headers.get("content-type"), /^text\/plain/);
        assert.match(llms.text, /^# Koko\n\n> /);
        assert.equal(containsNoindex(llms.response.headers.get("x-robots-tag")), !production);
        const llmsLinks = [...llms.text.matchAll(/\]\((https:\/\/kokoio\.com[^)]+)\):/g)].map(m => m[1]);
        assert.equal(new Set(llmsLinks).size, llmsLinks.length, label + " duplicate llms links");
        assert.deepEqual(new Set(llmsLinks), production ? new Set(locations) : new Set(), label + " llms canonical inventory");
        if (production) for (const heading of ["Projects", "Documentation", "Engineering notes", "Optional"]) {
            assert.ok(llms.text.includes("## " + heading + "\n"), label + " llms heading " + heading);
        }

        const ard = await fetchText(origin, "/.well-known/ard.json");
        const catalog = await fetchText(origin, "/.well-known/ai-catalog.json");
        for (const resource of [ard, catalog]) {
            assert.equal(resource.response.status, 200, label + " discovery manifest status");
            assert.match(resource.response.headers.get("content-type"), /^application\/ai-catalog\+json/);
            assert.equal(containsNoindex(resource.response.headers.get("x-robots-tag")), !production);
        }
        assert.equal(ard.text, catalog.text, label + " matching catalog aliases");
        const data = JSON.parse(ard.text);
        assert.equal(data.specVersion, "1.0");
        assert.equal(data.entries.length, production ? 2 : 0);
        const identifiers = new Set();
        for (const entry of data.entries) {
            assert.match(entry.identifier, /^urn:air:kokoio\.com:[\w.-]+:[\w.-]+$/);
            assert.ok(!identifiers.has(entry.identifier));
            identifiers.add(entry.identifier);
            assert.ok(entry.displayName && entry.description && entry.representativeQueries.length >= 2);
            const target = new URL(entry.url);
            assert.equal(target.origin, canonicalOrigin);
            const resource = await fetchText(origin, target.pathname);
            assert.equal(resource.response.status, 200);
            assert.equal(resource.response.headers.get("content-type").split(";")[0], entry.type);
        }
        const ardHead = await fetchText(origin, "/.well-known/ard.json", { method: "HEAD" });
        assert.equal(ardHead.response.status, 200);
        assert.equal(ardHead.text, "");
        const ardConditional = await fetchText(origin, "/.well-known/ard.json", { headers: { "if-none-match": ard.response.headers.get("etag") } });
        assert.equal(ardConditional.response.status, 304);

        const feed = await fetchText(origin, "/feed.xml");
        assert.equal(feed.response.status, 200, label + " RSS status");
        assert.match(feed.response.headers.get("content-type") || "", /application\/rss\+xml/i, label + " RSS content type");
        const feedEtag = feed.response.headers.get("etag");
        assert.ok(feedEtag, label + " feed ETag");
        const feedConditional = await fetchText(origin, "/feed.xml", { headers: { "if-none-match": feedEtag } });
        assert.equal(feedConditional.response.status, 304, label + " conditional feed GET");
        const image = await fetch(origin + "/opengraph-image", { signal: AbortSignal.timeout(10000) });
        assert.equal(image.status, 200, label + " OG image asset status");
        assert.equal(image.headers.get("content-type"), "image/png", label + " OG image MIME type");
        const png = Buffer.from(await image.arrayBuffer());
        assert.ok(png.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10])), label + " OG image PNG signature");
        const items = [...feed.text.matchAll(/<item\b[^>]*>([\s\S]*?)<\/item>/gi)].map(match => match[1]);
        const itemPaths = new Set();
        for (const item of items) {
            const href = only(xmlValues(item, "link"), label + " RSS item link");
            const guid = only(xmlValues(item, "guid"), label + " RSS item guid");
            const published = only(xmlValues(item, "pubDate"), label + " RSS publication date");
            assert.equal(guid, href, label + " RSS canonical guid");
            const path = new URL(href).pathname;
            assert.equal(href, canonicalOrigin + path, label + " RSS canonical URL");
            assert.ok(!itemPaths.has(path), label + " duplicate feed item");
            itemPaths.add(path);
            assert.ok(Number.isFinite(Date.parse(published)), label + " RSS parseable publication date " + path);
            // RSS RFC822 uses second resolution; tolerate fractional seconds.
            assert.equal(Math.floor(Date.parse(published) / 1000), Math.floor((articleDates.get(path) ?? NaN) / 1000), label + " RSS/JSON-LD dates differ " + path);
        }
        assert.deepEqual(itemPaths, articlePaths, label + " RSS post inventory");

        const health = await fetchText(origin, "/health");
        assert.equal(health.response.status, 200, label + " health status");
        assert.ok(containsNoindex(health.response.headers.get("x-robots-tag")), label + " health noindex");
        for (const missing of ["/does-not-exist-seo", "/docs/unknown", "/docs/projects/unknown", "/blog/unknown", "/blog/category/unknown", "/benchmarks/unknown", "/projects/unknown"]) {
            const response = await fetchText(origin, missing);
            assert.equal(response.response.status, 404, label + " true 404 " + missing);
            assert.ok(containsNoindex(response.response.headers.get("x-robots-tag")), label + " 404 noindex " + missing);
            assert.doesNotMatch(response.text, /rel="canonical"/i, label + " 404 canonical absent " + missing);
        }

        // Tracking URL must never become a different canonical or index entry.
        const query = await fetchText(origin, "/docs?utm_source=seo-smoke");
        assert.equal(query.response.status, 200, label + " query parameter route");
        const queryHead = query.text.match(/<head\b[^>]*>([\s\S]*?)<\/head>/i)?.[1] || "";
        const queryCanonical = only(tags(queryHead, "link").filter(tag => (tag.get("rel") || "").toLowerCase() === "canonical").map(tag => tag.get("href")), label + " query canonical");
        assert.equal(queryCanonical, canonicalOrigin + "/docs", label + " query parameter canonical");

        const pageOne = await fetchText(origin, "/blog");
        assert.equal(pageOne.response.status, 200);
        assert.equal((pageOne.text.match(/data-featured="true"/g) || []).length, 1);
        assert.equal((pageOne.text.match(/class="journal-excerpt"/g) || []).length, 6);
        const postLinks = (html) => [...html.matchAll(/class="journal-post-link" href="([^"]+)"/g)].map(match => match[1]);
        const pageCount = Math.ceil(articlePaths.size / 6);
        const pages = [pageOne];
        for (let page = 2; page <= pageCount; page += 1) {
            const response = await fetchText(origin, `/blog?page=${page}`);
            assert.equal(response.response.status, 200, `${label} blog pagination page ${page}`);
            assert.match(response.text, new RegExp(`Page ${page} of ${pageCount}`), label + " blog pagination label");
            assert.doesNotMatch(response.text, /data-featured="true"/, label + " featured belongs exclusively to first page");
            pages.push(response);
        }
        const firstLinks = postLinks(pageOne.text);
        const allLinks = pages.flatMap(page => postLinks(page.text));
        assert.equal(firstLinks[0], "/blog/kokoio-platform-architecture", label + " editorial feature");
        assert.equal(new Set(allLinks).size, articlePaths.size, label + " unique paginated posts");
        assert.deepEqual(new Set(allLinks), articlePaths, label + " complete blog inventory");
        assert.match(pages[1].text, /href="\/blog" rel="prev"/, label + " blog pagination previous link");
        const invalidPage = await fetchText(origin, "/blog?page=999");
        assert.equal(invalidPage.response.status, 404, label + " invalid blog pagination page");

        const slash = await fetchText(origin, "/docs/");
        assert.equal(slash.response.status, 308, label + " trailing slash redirect");
        const location = new URL(slash.response.headers.get("location"), origin);
        assert.equal(location.pathname, "/docs", label + " trailing slash redirect must target canonical");
        console.log(`PASS: ${label} ${paths.length} HTML routes, ${locations.length} sitemap entries, ${items.length} RSS items; canonical, headers, metadata, JSON-LD, 404, robots, llms, ARD`);
    } finally {
        server.kill("SIGTERM");
        if (server.exitCode === null && server.signalCode === null) {
            await Promise.race([
                new Promise(resolve => server.once("exit", resolve)),
                sleep(2000).then(() => server.kill("SIGKILL")),
            ]);
        }
    }
}

await run(false, 18081);
await run(true, 18082);
if (warnings.size) {
    console.warn("Non-blocking editorial/legacy link findings:");
    for (const warning of [...warnings].sort()) console.warn("  " + warning);
}
console.log("PASS: technical SEO release gate");
