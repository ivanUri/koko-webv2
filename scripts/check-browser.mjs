// Native UI smoke test, using Chrome's built-in DevTools Protocol and Node 22.
// No browser automation package or frontend dependency is required.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";

const port = 18080;
const origin = `http://127.0.0.1:${port}`;
const profile = await mkdtemp(join(tmpdir(), "koko-ui-"));
const server = spawn(process.env.KOKO_WEB_BINARY || "zig-out/bin/koko-web", [String(port)], { stdio: ["ignore", "ignore", "pipe"] });
let serverLog = "";
server.stderr.on("data", chunk => { serverLog = (serverLog + chunk).slice(-8000); });
const chrome = spawn(process.env.CHROME_BIN || "google-chrome", [
  "--headless", "--no-sandbox", "--disable-dev-shm-usage", "--no-first-run",
  "--remote-debugging-port=0", `--user-data-dir=${profile}`, "about:blank",
], { stdio: "ignore" });
let socket;
let browserError;
chrome.on("error", error => { browserError = error; });
server.on("error", error => { browserError = error; });

async function until(fn, label) {
  for (let i = 0; i < 100; i++) {
    if (browserError) throw browserError;
    try { const result = await fn(); if (result) return result; } catch {}
    await sleep(100);
  }
  throw new Error(`Timed out: ${label}`);
}

try {
  // Wait for this server's own announcement, so that another process on the
  // port is never the thing under test.
  await until(() => serverLog.includes(origin), "server start");
  await until(async () => (await fetch(origin + "/health")).ok, "native server");
  const debugPort = await until(async () => Number((await readFile(join(profile, "DevToolsActivePort"), "utf8")).split("\n")[0]), "Chrome");
  const target = await until(async () => (await (await fetch(`http://127.0.0.1:${debugPort}/json/list`)).json()).find(t => t.type === "page"), "Chrome page");
  socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    socket.addEventListener("open", resolve, { once: true });
    socket.addEventListener("error", reject, { once: true });
  });
  let id = 0;
  const pending = new Map();
  const errors = [];
  socket.addEventListener("message", event => {
    const message = JSON.parse(event.data);
    if (message.method === "Runtime.exceptionThrown") errors.push(message.params.exceptionDetails.text);
    if (message.method === "Log.entryAdded" && message.params.entry.level === "error") errors.push(message.params.entry.text);
    if (message.id && pending.has(message.id)) {
      const { resolve, reject } = pending.get(message.id);
      pending.delete(message.id);
      if (message.error) reject(new Error(message.error.message));
      else resolve(message.result);
    }
  });
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    const key = ++id; pending.set(key, { resolve, reject });
    socket.send(JSON.stringify({ id: key, method, params }));
  });
  const evaluate = async expression => {
    const result = await send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true });
    if (result.exceptionDetails) throw new Error(result.exceptionDetails.text);
    return result.result.value;
  };
  await send("Page.enable");
  await send("Runtime.enable");
  await send("Log.enable");
  await send("Emulation.setEmulatedMedia", { features: [{ name: "prefers-reduced-motion", value: "reduce" }] });
  async function navigate(path) {
    await send("Page.navigate", { url: origin + path });
    await until(() => evaluate(`location.pathname === ${JSON.stringify(path)} && document.readyState === "complete"`), path);
    await evaluate("document.fonts.ready.then(() => true)");
  }
  await send("Accessibility.enable");
  await navigate("/");
  const discovery = await evaluate(`Promise.all(["/robots.txt", "/llms.txt", "/.well-known/ard.json", "/.well-known/ai-catalog.json"].map(async path => {
    const response = await fetch(path); return [path, response.status, (await response.text()).length];
  }))`);
  assert(discovery.every(([, status, length]) => status === 200 && length > 0), "same-origin discovery resources blocked");
  for (const width of [390, 768, 1440, 1920, 2560, 3840]) {
    await send("Emulation.setDeviceMetricsOverride", { width, height: 900, deviceScaleFactor: 1, mobile: false });
    for (const path of ["/", "/ecosystem", "/core", "/projects/web-framework", "/projects/storage", "/projects/idl", "/projects/v8", "/compatibility", "/benchmarks", "/benchmarks/core", "/benchmarks/web-framework", "/benchmarks/methodology", "/docs", "/docs/projects/core", "/docs/projects/sdk", "/docs/quickstart", "/docs/mcp", "/blog", "/blog/category/web-framework", "/blog/category/idl", "/blog/category/tools", "/blog/kokoio-platform-architecture", "/blog/what-is-kokow-native-zig-web-framework"]) {
      await navigate(path);
      if (width === 1440) {
        const { nodes } = await send("Accessibility.getFullAXTree");
        const visible = nodes.filter(node => !node.ignored);
        assert.equal(visible.filter(node => node.role?.value === "main").length, 1, path + " main landmark");
        const unnamed = visible.filter(node => ["button", "link", "textbox", "searchbox", "combobox", "checkbox", "radio"].includes(node.role?.value) && !String(node.name?.value || "").trim());
        assert.deepEqual(unnamed.map(node => node.role?.value), [], path + " unnamed interactive AX nodes");
      }
      assert(await evaluate("document.documentElement.scrollWidth <= innerWidth + 1"), `Overflow: ${path} at ${width}px`);
      if (path === "/projects/v8") {
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert.equal(await evaluate("document.querySelector('h1').textContent"), "Koko V8");
        assert.equal(await evaluate("document.querySelectorAll('.v8-layer').length"), 4);
        assert.equal(await evaluate("document.querySelectorAll('.v8-feature').length"), 6);
        assert.equal(await evaluate("document.querySelectorAll('.v8-build-flow li').length"), 4);
        assert.equal(await evaluate("document.querySelectorAll('.v8-section-nav a').length"), 5);
        assert(await evaluate("[...document.querySelectorAll('.v8-section-nav a')].every(a=>document.getElementById(a.hash.slice(1)))"));
        assert(await evaluate("document.querySelector('.v8-code code').textContent.includes('v8.Script.compile(context, source, null)')"));
        assert(await evaluate("document.querySelector('.v8-terminal code').textContent.includes('bash scripts/build-prebuilt.sh release')"));
        assert(await evaluate("document.querySelector('#distribution').textContent.includes('not validated releases')"));
        assert(await evaluate("getComputedStyle(document.querySelector('.v8-hero-grid')).gridTemplateColumns.split(' ').length === (innerWidth <= 960 ? 1 : 2)"));
        assert(await evaluate("[...document.querySelectorAll('.v8-blueprint,.v8-architecture-flow,.v8-code,.v8-lifecycle,.v8-feature,.v8-build-flow,.v8-terminal')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: await evaluate("({x:0,y:0,width:innerWidth,height:document.documentElement.scrollHeight,scale:1})") });
          await writeFile(`ui-screenshots/koko-v8-${width}.png`, Buffer.from(data, "base64"));
        }
        await evaluate("document.querySelectorAll('.v8-section-nav a')[3].click();true");
        await until(() => evaluate("location.hash==='#distribution'"), "V8 distribution anchor");
        await until(() => evaluate("document.querySelectorAll('.v8-section-nav [aria-current=location]').length===1"), "V8 active navigation");
      }
      if (path === "/projects/idl") {
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert.equal(await evaluate("document.querySelector('h1').textContent"), "Koko IDL");
        assert.equal(await evaluate("document.querySelectorAll('.idl-blueprint-stage').length"), 4);
        assert.equal(await evaluate("document.querySelectorAll('.idl-pipeline li').length"), 5);
        assert.equal(await evaluate("document.querySelectorAll('.idl-feature').length"), 4);
        assert.equal(await evaluate("document.querySelectorAll('.idl-section-nav a').length"), 6);
        assert(await evaluate("[...document.querySelectorAll('.idl-section-nav a')].every(a=>document.getElementById(a.hash.slice(1)))"));
        assert(await evaluate("document.querySelector('.idl-editor code').textContent.includes('interface Calculator')"));
        assert(await evaluate("document.querySelector('#example').textContent.includes('not literal generated output')"));
        assert(await evaluate("document.querySelector('.idl-terminal code').textContent.includes('zig build run -- check examples/calculator.idl')"));
        assert(await evaluate("getComputedStyle(document.querySelector('.idl-hero-grid')).gridTemplateColumns.split(' ').length === (innerWidth <= 960 ? 1 : 2)"));
        assert(await evaluate("[...document.querySelectorAll('.idl-blueprint,.idl-editor,.idl-pipeline,.idl-feature,.idl-integration-grid,.idl-terminal')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: await evaluate("({x:0,y:0,width:innerWidth,height:document.documentElement.scrollHeight,scale:1})") });
          await writeFile(`ui-screenshots/koko-idl-${width}.png`, Buffer.from(data, "base64"));
        }
        await evaluate("document.querySelectorAll('.idl-section-nav a')[4].click();true");
        await until(() => evaluate("location.hash==='#integration'"), "IDL integration anchor");
        await until(() => evaluate("document.querySelectorAll('.idl-section-nav [aria-current=location]').length===1"), "IDL active navigation");
      }
      if (path === "/projects/storage") {
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert.equal(await evaluate("document.querySelector('h1').textContent"), "KokoB");
        assert.equal(await evaluate("document.querySelectorAll('.kb-feature').length"), 6);
        assert.equal(await evaluate("document.querySelectorAll('.kb-section-nav a').length"), 5);
        assert(await evaluate("[...document.querySelectorAll('.kb-section-nav a')].every(a=>document.getElementById(a.hash.slice(1)))"));
        assert.deepEqual(await evaluate("[...document.querySelectorAll('.kb-chunk-cell span')].map(el=>el.textContent)"), ["A","A","A","B","D","D","C","C","E"]);
        assert.deepEqual(await evaluate("[...document.querySelectorAll('.kb-chunk-pool span')].map(el=>el.textContent)"), ["A","B","C","D","E"]);
        assert.equal(await evaluate("document.querySelectorAll('.kb-chunk-cell.kb-reused').length"), 4);
        assert(await evaluate("document.querySelector('.kb-revision-figure figcaption').textContent.includes('not a performance benchmark')"));
        assert(await evaluate("document.querySelector('.kb-terminal code').textContent.includes('kokob version .kokob history project document')"));
        assert(await evaluate("getComputedStyle(document.querySelector('.kb-hero-grid')).gridTemplateColumns.split(' ').length === (innerWidth <= 760 ? 1 : 2)"));
        assert(await evaluate("[...document.querySelectorAll('.kb-revision-figure,.kb-architecture-flow,.kb-feature,.kb-use-grid,.kb-terminal')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: await evaluate("({x:0,y:0,width:innerWidth,height:document.documentElement.scrollHeight,scale:1})") });
          await writeFile(`ui-screenshots/kokob-${width}.png`, Buffer.from(data, "base64"));
        }
        await evaluate("document.querySelector('.kb-section-nav a[href=\"#use-cases\"]').click();true");
        await until(() => evaluate("location.hash==='#use-cases'"), "KokoB use-case anchor");
        await until(() => evaluate("document.querySelectorAll('.kb-section-nav [aria-current=location]').length===1"), "KokoB active navigation");
      }
      if (path === "/projects/web-framework") {
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert.equal(await evaluate("document.querySelector('h1').textContent"), "KokoW");
        assert.equal(await evaluate("document.querySelectorAll('.kw-feature').length"), 6);
        assert.equal(await evaluate("document.querySelectorAll('.kw-section-nav a').length"), 5);
        assert(await evaluate("[...document.querySelectorAll('.kw-section-nav a')].every(a=>document.getElementById(a.hash.slice(1)))"));
        assert(await evaluate("document.querySelector('.kw-code').textContent.includes('/hello/:name')"));
        assert(await evaluate("document.querySelector('.kw-response').textContent.includes('200 OK')"));
        assert(await evaluate("document.querySelector('.kw-terminal code').textContent === 'zig build run -- 8080'"));
        assert(await evaluate("document.querySelector('.kw-site-preview').getAttribute('href') === '/'"));
        assert(await evaluate("getComputedStyle(document.querySelector('.kw-hero-grid')).gridTemplateColumns.split(' ').length === (innerWidth <= 760 ? 1 : 2)"));
        assert(await evaluate("[...document.querySelectorAll('.kw-code-window,.kw-contract-flow,.kw-feature,.kw-runtime,.kw-site-preview,.kw-terminal')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: await evaluate("({x:0,y:0,width:innerWidth,height:document.documentElement.scrollHeight,scale:1})") });
          await writeFile(`ui-screenshots/kokow-${width}.png`, Buffer.from(data, "base64"));
        }
        await evaluate("document.querySelector('.kw-section-nav a[href=\"#built-with\"]').click();true");
        await until(() => evaluate("location.hash==='#built-with'"), "KokoW showcase anchor");
        await until(() => evaluate("document.querySelectorAll('.kw-section-nav [aria-current=location]').length===1"), "KokoW active navigation");
      }
      if (path === "/core") {
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert.equal(await evaluate("document.querySelector('h1').textContent"), "Koko Core");
        assert.equal(await evaluate("document.querySelectorAll('.core-feature').length"), 6);
        assert.equal(await evaluate("document.querySelectorAll('.core-section-nav a').length"), 5);
        assert(await evaluate("[...document.querySelectorAll('.core-section-nav a')].every(a=>document.getElementById(a.hash.slice(1)))"));
        assert(await evaluate("document.querySelector('.core-benchmark').textContent.includes('2026-06-29')"));
        assert(await evaluate("document.querySelector('.core-button-primary').getAttribute('href')==='/docs/quickstart'"));
        assert(await evaluate("getComputedStyle(document.querySelector('.core-hero-grid')).gridTemplateColumns.split(' ').length === (innerWidth <= 670 ? 1 : 2)"));
        assert(await evaluate("[...document.querySelectorAll('.core-engine-art,.core-flow,.core-feature,.core-benchmark-row')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: await evaluate("({x:0,y:0,width:innerWidth,height:document.documentElement.scrollHeight,scale:1})") });
          await writeFile(`ui-screenshots/core-${width}.png`, Buffer.from(data, "base64"));
        }
        await evaluate("document.querySelector('.core-section-nav a[href=\"#benchmarks\"]').click();true");
        await until(() => evaluate("location.hash==='#benchmarks'"), "Core benchmark anchor");
      }
      if (path === "/") {
        assert.equal(await evaluate("document.querySelectorAll('.flagship-item').length"), 4);
        assert.equal(await evaluate("document.querySelectorAll('.foundation-strip').length"), 0);
        assert.equal(await evaluate("document.querySelectorAll('.directory-item').length"), 8);
        assert.equal(await evaluate("document.querySelectorAll('.foundation-art').length"), 4);
        assert(await evaluate("getComputedStyle(document.querySelector('.home-hero-inner')).textAlign === 'center'"));
        assert(await evaluate("getComputedStyle(document.querySelector('.landing-foundations .foundation-intro')).textAlign === 'left'"));
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.home-hero h1 br')).display === 'none'"), width < 1024);
        assert(await evaluate("[...document.querySelectorAll('.foundation-art, .flagship-item, .flagship-name, .sdk-window')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        assert.equal(await evaluate("document.querySelectorAll('.landing-notes > a').length"), 1);
        assert(await evaluate("document.querySelectorAll('h1').length === 1"));
        assert(await evaluate("[...document.querySelectorAll('.flagship-item, .directory-item, .landing-notes > a')].every(a=>a.getAttribute('href').startsWith('/'))"));
        assert(await evaluate("document.fonts.check('16px KokoSans') && document.fonts.check('16px KokoMono') && document.fonts.check('16px KokoPixel')"));
        assert(await evaluate("document.querySelector('.hero-wave').width === 960"));
        const dimensions = await evaluate("({ canvas: document.querySelector('.hero-wave').getBoundingClientRect().width, hero: document.querySelector('.home-hero').getBoundingClientRect().width, viewport: document.documentElement.clientWidth })");
        assert(Math.abs(dimensions.canvas - dimensions.viewport) <= 1, JSON.stringify(dimensions));
        assert(Math.abs(dimensions.hero - dimensions.viewport) <= 1, JSON.stringify(dimensions));
        assert(await evaluate("Math.abs(document.querySelector('.home-hero').getBoundingClientRect().left) <= 1"));
        assert(await evaluate("document.querySelector('.home-hero-content').getBoundingClientRect().width <= 1280"));
        assert(await evaluate("getComputedStyle(document.querySelector('.home-hero h1')).fontFamily.includes('KokoPixel')"));
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.home-hero h1')).fontSize"), width < 640 ? "36px" : width < 768 ? "48px" : "72px");
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.home-hero h1')).fontWeight"), "600");
        assert(await evaluate("getComputedStyle(document.querySelector('#flagship h2')).fontFamily.includes('KokoPixel')"));
        assert(await evaluate("getComputedStyle(document.querySelector('.flagship-list')).display === 'flex'"));
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.landing-foundations')).gridTemplateColumns.split(' ').length"), width < 768 ? 1 : 2);
        assert(await evaluate("document.querySelector('.landing-foundations').getBoundingClientRect().width <= 1024"));
        assert(await evaluate("document.querySelector('.flagship-list').getBoundingClientRect().width <= 550"));
        assert(await evaluate("Math.abs(document.querySelector('.landing-foundations').getBoundingClientRect().left * 2 + document.querySelector('.landing-foundations').getBoundingClientRect().width - document.documentElement.clientWidth) <= 2"));
        assert(await evaluate("document.querySelector('.sdk-window code').innerText.includes('w.Route')"));
        assert(await evaluate("document.querySelector('.home-hero .action').getAttribute('href') === '/ecosystem'"));
        assert(await evaluate("document.fonts.load('16px KokoSans').then(f => f.length > 0)"));
        assert(await evaluate("document.fonts.load('700 16px KokoMono').then(f => f.length > 0)"));
        assert(await evaluate("document.fonts.load('600 48px KokoPixel').then(f => f.length > 0)"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const size = await send("Page.getLayoutMetrics");
          const { data } = await send("Page.captureScreenshot", {
            format: "png", captureBeyondViewport: true,
            clip: { x: 0, y: 0, width: size.cssContentSize.width, height: size.cssContentSize.height, scale: 1 }
          });
          await writeFile(`ui-screenshots/home-${width}.png`, Buffer.from(data, "base64"));
          const hero = await send("Page.captureScreenshot", { format: "png" });
          await writeFile(`ui-screenshots/hero-${width}.png`, Buffer.from(hero.data, "base64"));
        }
        assert(await evaluate("document.querySelectorAll('.steps button')[1].click(); document.querySelector('#how-it-works code').innerText.includes('serve')"));
        assert(await evaluate("[...document.querySelectorAll('.sdk-window button')].find(b=>b.innerText==='Agent').click(); document.querySelector('.sdk-window code').innerText.includes('semanticTree')"));
        if (width === 390) assert(await evaluate("document.querySelector('.mobile-menu summary').click(); document.querySelector('.mobile-menu').open"));
      }
      if (path === "/ecosystem") {
        assert.equal(await evaluate("document.querySelectorAll('.registry-row').length"), 12);
        assert.equal(await evaluate("document.querySelectorAll('.registry-group').length"), 5);
        assert.equal(await evaluate("document.querySelectorAll('.registry-nav a').length"), 6);
        assert.equal(await evaluate("document.querySelectorAll('.registry-group-name').length"), 5);
        assert.deepEqual(await evaluate("[...document.querySelectorAll('.registry-count')].map(el=>Number(el.textContent))"), [12,4,2,4,1,1]);
        assert.deepEqual(await evaluate("[...document.querySelectorAll('.registry-group')].map(g=>g.querySelectorAll('.registry-row').length)"), [4,2,4,1,1]);
        assert(await evaluate("[...document.querySelectorAll('.registry-nav a')].every(a=>document.querySelector(a.getAttribute('href')))"));
        assert(await evaluate("[...document.querySelectorAll('.registry-project')].every(a=>a.getAttribute('href')==='/core'||a.getAttribute('href').startsWith('/projects/'))"));
        assert.equal(await evaluate("new Set([...document.querySelectorAll('.registry-project')].map(a=>a.getAttribute('href'))).size"), 12);
        assert.equal(await evaluate("document.querySelectorAll('.registry-status').length"), 2);
        assert(await evaluate("document.querySelector('#applications .registry-status').textContent.includes('In development')"));
        assert(await evaluate("document.querySelector('#research .registry-status').textContent.includes('Experimental')"));
        assert(await evaluate("document.querySelector('.registry').getBoundingClientRect().width <= 1328"));
        assert(await evaluate("getComputedStyle(document.querySelector('.registry-intro h1')).fontFamily.includes('KokoPixel')"));
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.registry-layout')).gridTemplateColumns.split(' ').length"), width < 900 ? 1 : 2);
        assert.equal(await evaluate("getComputedStyle(document.querySelector('#flagship .registry-items')).gridTemplateColumns.split(' ').length"), width < 600 ? 1 : 2);
        assert.equal(await evaluate("document.querySelectorAll('.registry-icon[aria-hidden=true]').length"), 12);
        assert.equal(await evaluate("document.querySelectorAll('.registry-role').length"), 12);
        assert(await evaluate("[...document.querySelectorAll('.registry-project')].every(a=>a.querySelector('.registry-project-name').textContent.trim() && a.querySelector('.registry-purpose').textContent.trim())"));
        assert(await evaluate("[...document.querySelectorAll('.registry-row,.registry-project,.registry-purpose')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const size = await send("Page.getLayoutMetrics");
          const { data } = await send("Page.captureScreenshot", {
            format: "png", captureBeyondViewport: true,
            clip: { x: 0, y: 0, width: size.cssContentSize.width, height: size.cssContentSize.height, scale: 1 }
          });
          await writeFile(`ui-screenshots/ecosystem-${width}.png`, Buffer.from(data, "base64"));
        }
      }
      if (path.startsWith("/blog/") && !path.startsWith("/blog/category/")) {
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert(await evaluate("document.querySelector('.journal-detail').getBoundingClientRect().width <= 1328"));
        assert.equal(await evaluate("document.querySelectorAll('.journal-detail-topics [aria-current=true]').length"), 1);
        assert.equal(await evaluate("document.querySelectorAll('.journal-detail-toc a').length"), await evaluate("document.querySelectorAll('.journal-article h2').length"));
        assert(await evaluate("[...document.querySelectorAll('.journal-detail-toc a,.journal-mobile-toc a')].every(a=>document.getElementById(a.hash.slice(1)))"));
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.journal-detail-toc')).display !== 'none'"), width >= 1200);
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.journal-mobile-toc')).display !== 'none'"), width < 1200);
        assert.equal(await evaluate("document.querySelectorAll('.journal-related a').length"), 2);
        assert(await evaluate("[...document.querySelectorAll('.journal-related a')].every(a=>a.pathname!==location.pathname)"));
        if (path.endsWith("kokoio-platform-architecture") && (width === 390 || width === 1440)) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png" });
          await writeFile(`ui-screenshots/blog-detail-${width}.png`, Buffer.from(data, "base64"));
        }
      }
      if (path === "/blog" || path.startsWith("/blog/category/")) {
        const expected = path === "/blog" ? 6 : path.endsWith("/web-framework") ? 5 : path.endsWith("/idl") ? 2 : 0;
        assert.equal(await evaluate("document.querySelectorAll('.journal-post').length"), expected);
        assert.equal(await evaluate("document.querySelectorAll('.journal-topic-list a').length"), 7);
        assert.equal(await evaluate("document.querySelectorAll('.journal-topic-list [aria-current=page]').length"), 1);
        assert.equal(await evaluate("document.querySelector('.journal-topic-list [aria-current=page]').getAttribute('href')"), path);
        const total = path === "/blog" ? 11 : expected;
        assert.equal(await evaluate("document.querySelector('.journal-count').textContent.trim()"), total + (total === 1 ? " article" : " articles"));
        assert.equal(await evaluate("Boolean(document.querySelector('.journal-empty'))"), expected === 0);
        assert.equal(await evaluate("Boolean(document.querySelector('.journal-pagination'))"), path === "/blog");
        assert(await evaluate("document.querySelector('.journal').getBoundingClientRect().width <= 1328"));
        assert(await evaluate("getComputedStyle(document.querySelector('.journal-intro h1')).fontFamily.includes('KokoPixel')"));
        assert.equal(await evaluate("getComputedStyle(document.querySelector('.journal-layout')).gridTemplateColumns.split(' ').length"), width < 900 ? 1 : 2);
        assert(await evaluate("document.querySelector('.journal-rss').getAttribute('href') === '/feed.xml'"));
        assert.deepEqual(await evaluate("[...document.querySelectorAll('.journal-topic-count')].map(el=>Number(el.textContent))"), [11,1,1,5,2,2,0]);
        assert.equal(await evaluate("document.querySelectorAll('.journal-excerpt').length"), expected);
        assert.equal(await evaluate("document.querySelectorAll('.journal-post[data-featured]').length"), path === "/blog" ? 1 : 0);
        assert(await evaluate("[...document.querySelectorAll('.journal-post,.journal-feed,.journal-sidebar')].every(el=>{const r=el.getBoundingClientRect();return r.left>=-1&&r.right<=innerWidth+1})"));
        if (path === "/blog") {
          assert.equal(await evaluate("document.querySelector('.journal-post[data-featured] .journal-post-link').getAttribute('href')"), "/blog/kokoio-platform-architecture");
          assert.equal(await evaluate("document.querySelector('.journal-posts .journal-post-link').getAttribute('href')"), "/blog/koko-core-stable-execution-boundary");
          assert.equal(await evaluate("document.querySelectorAll('.journal-diagram-node').length"), 3);
          assert.equal(await evaluate("getComputedStyle(document.querySelector('.journal-post[data-featured]')).gridTemplateColumns.split(' ').length"), width < 600 ? 1 : 2);
        }

        if (path === "/blog" && (width === 390 || width === 1440)) {
          await mkdir("ui-screenshots", { recursive: true });
          const size = await send("Page.getLayoutMetrics");
          const { data } = await send("Page.captureScreenshot", {
            format: "png", captureBeyondViewport: true,
            clip: { x: 0, y: 0, width: size.cssContentSize.width, height: size.cssContentSize.height, scale: 1 }
          });
          await writeFile(`ui-screenshots/blog-${width}.png`, Buffer.from(data, "base64"));
        }
      }
      if (path === "/compatibility") {
        assert.equal(await evaluate("document.querySelectorAll('.dashboard-table tbody tr').length"), 50);
        assert(await evaluate("document.querySelector('.dash-pagination').innerText.includes('1204 matching APIs')"));
        assert(await evaluate("[...document.querySelectorAll('.dash-pagination button')].find(b=>b.innerText==='Next').click(); document.querySelector('.dash-pagination').innerText.includes('Page 2')"));
        assert(await evaluate(`(() => { const s=document.querySelector('[data-bench-workload]'); s.value='1'; s.dispatchEvent(new Event('change')); const passed=document.querySelector('[data-bench-workload-panel="0"]').hidden && !document.querySelector('[data-bench-workload-panel="1"]').hidden; s.value='0'; s.dispatchEvent(new Event('change')); return passed; })()`));
      }
      if (path === "/benchmarks") {
        assert.equal(await evaluate("document.querySelectorAll('.bench-card').length"), 4);
        assert.equal(await evaluate("document.querySelectorAll('.bench-suite-row').length"), 8);
        assert(await evaluate("document.querySelector('.bench-hub').getBoundingClientRect().width<=1328"));
        assert(await evaluate("document.querySelector('.bench-runs').textContent.includes('Historical')"));
        assert(await evaluate("document.querySelector('.bench-chart-panel').textContent.includes('188.57')"));
        assert(await evaluate("const s=document.querySelector('[data-bench-workload]');s.value='1';s.dispatchEvent(new Event('change'));document.querySelector('[data-bench-workload-panel=\"0\"]').hidden && !document.querySelector('[data-bench-workload-panel=\"1\"]').hidden"));
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png" });
          await writeFile(`ui-screenshots/benchmarks-${width}.png`, Buffer.from(data, "base64"));
        }
      }
      if (path === "/benchmarks/core") {
        assert.equal(await evaluate("document.querySelectorAll('[data-bench-metric]').length"), 72);
        assert(await evaluate(`document.querySelector('[data-metric-filter="1"]').click();document.querySelectorAll('[data-bench-metric][hidden]').length>0`));
      }
      if (path === "/benchmarks/web-framework") assert(await evaluate("document.querySelector('.bench-pending').textContent.includes('Awaiting benchmark import')"));
      if (path === "/benchmarks/methodology") assert(await evaluate("document.querySelector('.bench-methodology').textContent.includes('Required provenance')"));
      if (path === "/docs" || path.startsWith("/docs/")) {
        const hub = path === "/docs";
        const sdk = path === "/docs/quickstart" || path === "/docs/projects/sdk";
        const index = path.startsWith("/docs/projects/");
        const count = hub ? 12 : sdk ? 6 : 20;
        assert.equal(await evaluate("document.querySelectorAll('.docs-nav-link:not(.docs-project-link)').length + document.querySelectorAll('.docs-project-link').length"), count);
        assert.equal(await evaluate("document.querySelectorAll('.docs-nav a[aria-current=page]').length"), 1);
        assert.equal(await evaluate("document.querySelectorAll('h1').length"), 1);
        assert(await evaluate("Array.from(document.querySelectorAll('.docs-toc nav a')).every(a=>document.getElementById(a.hash.slice(1)))"));
        assert(await evaluate("document.querySelector('.docs-shell').getBoundingClientRect().width <= 1336"));
        assert.equal(await evaluate("document.querySelector('.docs-navigation').open"), width > 850);
        if (hub) {
          assert.equal(await evaluate("document.querySelectorAll('.docs-project-row').length"), 12);
          assert.equal(await evaluate("document.querySelectorAll('.docs-index-group').length"), 4);
          assert.equal(await evaluate("document.querySelectorAll('.docs-search-result').length"), 26);
          assert(await evaluate("getComputedStyle(document.querySelector('.docs-index h1')).fontFamily.includes('KokoPixel')"));
          assert(await evaluate("document.querySelector('.docs-install') === null"));
          assert(await evaluate("const s=document.querySelector('.docs-search input');document.querySelector('.docs-navigation').open=true;s.value='locators';s.dispatchEvent(new Event('input'));!document.querySelector('.docs-global-results').hidden&&[...document.querySelectorAll('.docs-search-result')].some(x=>!x.closest('[hidden]')&&x.textContent.includes('Koko SDK'))"));
          await evaluate("document.querySelector('.docs-search input').value='';document.querySelector('.docs-search input').dispatchEvent(new Event('input'));true");
          assert(await evaluate("document.querySelector('.docs-global-results').hidden && [...document.querySelectorAll('.docs-project-row')].every(x=>!x.closest('[hidden]'))"));
          await evaluate("document.querySelector('.docs-navigation').open=innerWidth>850;true");
        } else {
          assert.equal(await evaluate("document.querySelector('.docs-nav a[aria-current=page]').getAttribute('href')"), path);
          assert(await evaluate("document.querySelector('.docs-project-switch') !== null"));
          assert.equal(await evaluate("document.querySelector('.docs-project-overview').getAttribute('href')"), sdk ? "/docs/projects/sdk" : "/docs/projects/core");
          assert(await evaluate(sdk ? "[...document.querySelectorAll('.docs-nav-link')].every(a=>a.getAttribute('href')!=='/docs/mcp')" : "[...document.querySelectorAll('.docs-nav-link')].every(a=>a.getAttribute('href')!=='/docs/sdk-quickstart')"));
          if (index) {
            assert.equal(await evaluate("document.querySelectorAll('.docs-index-group .docs-row').length"), count);
            const term = sdk ? "locators" : "CDP";
            await evaluate(`document.querySelector('.docs-navigation').open=true;const s=document.querySelector('.docs-search input');s.value=${JSON.stringify(term)};s.dispatchEvent(new Event('input'));true`);
            assert(await evaluate("[...document.querySelectorAll('.docs-index-group .docs-row')].some(x=>!x.closest('[hidden]'))&&[...document.querySelectorAll('.docs-index-group .docs-row')].some(x=>x.closest('[hidden]'))"));
            await evaluate("document.querySelector('.docs-search input').value='';document.querySelector('.docs-search input').dispatchEvent(new Event('input'));document.querySelector('.docs-navigation').open=innerWidth>850;true");
          } else if (sdk) {
            assert(await evaluate("document.getElementById('1-install-the-sdk') !== null && document.querySelector('.docs-article pre code') !== null"));
          }
        }
        if (width === 390 || width === 1440) {
          await mkdir("ui-screenshots", { recursive: true });
          const { data } = await send("Page.captureScreenshot", { format: "png" });
          await writeFile(`ui-screenshots/${path.slice(1).replaceAll("/", "-")}-${width}.png`, Buffer.from(data, "base64"));
        }
      }
    }
  }
  await send("Page.navigate", { url: origin + "/blog?page=2" });
  await until(() => evaluate("location.pathname==='/blog' && location.search==='?page=2' && document.readyState==='complete'"), "blog page two");
  assert.equal(await evaluate("document.querySelectorAll('.journal-post').length"), 5);
  assert.equal(await evaluate("document.querySelectorAll('.journal-post[data-featured]').length"), 0);
  assert.equal(await evaluate("document.querySelector('.journal-page-label').textContent.trim()"), "Page 2 of 2");
  assert.deepEqual(errors, [], "No browser runtime or resource errors");
  console.log("PASS: native browser smoke (route/viewport checks, fonts, navigation, canvas, SDK, docs and dashboard interactions)");
} finally {
  socket?.close();
  chrome.kill();
  server.kill();
  await sleep(300);
  await rm(profile, { recursive: true, force: true }).catch(() => {});
}
