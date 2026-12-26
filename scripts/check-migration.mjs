import fs from "node:fs";
import assert from "node:assert/strict";
import crypto from "node:crypto";
const manifest = JSON.parse(fs.readFileSync("migration/route-manifest.json", "utf8"));
const pages = fs.readFileSync("src/presentation/legacy_pages.zig", "utf8");
const router = fs.readFileSync("src/interfaces/http/routes.zig", "utf8");
const routes = [...router.matchAll(/\.pattern = "([^"]+)"/g)].map(m=>m[1]);
const matches = (target, pattern) => {
  const a=target.split("/"), b=pattern.split("/");
  return a.length===b.length&&b.every((part,i)=>part.startsWith(":")?a[i].length>0:part===a[i]);
};
for(const path of manifest.routes) assert(routes.some(route=>matches(path,route)), "Missing route: "+path);
for(const m of pages.matchAll(/@embedFile\("([^"]+)"\)/g)) assert(fs.existsSync("src/presentation/"+m[1]),m[1]);
const gitBlob = file => { const data=fs.readFileSync(file); return crypto.createHash("sha1").update("blob "+data.length+"\0").update(data).digest("hex"); };
assert.equal(gitBlob("frontend/styles/legacy/app-globals.css"), "e362a6fc0257b4ab098ae3e4fb97a910245dc025");
assert.equal(gitBlob("frontend/styles/legacy/styles-globals.css"), "dc2aea17f375cac837b8e17755926ca8564c68f1");
assert.equal(manifest.docs,26);
// The journal registry and the manifest must describe the same pages.
const journal = fs.readFileSync("src/domain/posts.zig", "utf8");
const legacyTopicSource = journal.match(/pub const legacy_topics = \[_\]Topic\{([\s\S]*?)\n\};/);
assert(legacyTopicSource, "Missing legacy topic registry");
const [, postSource] = journal.split("pub const all = [_]Post{");
const slugs = source => [...source.matchAll(/\.slug = "([^"]+)"/g)].map(match => match[1]);
const posts = slugs(postSource), topics = slugs(legacyTopicSource[1]);
assert.equal(manifest.posts, posts.length);
assert.equal(manifest.categories, topics.length);
assert.deepEqual(new Set(manifest.routes.filter(path => /^\/blog\/(?!category\/)/.test(path))), new Set(posts.map(slug => "/blog/" + slug)));
assert.deepEqual(new Set(manifest.routes.filter(path => path.startsWith("/blog/category/"))), new Set(topics.map(slug => "/blog/category/" + slug)));
for (const slug of posts) assert(fs.existsSync("src/presentation/content/blog--" + slug + ".html"), slug);
console.log(`PASS: ${manifest.routes.length} page URLs, embedded content, both exact V1 stylesheets`);

// Documentation registry must cover every existing article, and every
// server-rendered TOC entry must point at a real, unique article heading.
const docsRegistry = fs.readFileSync("src/presentation/docs_registry.zig", "utf8").replace(/\r\n/g, "\n");
const docsEntries = [...docsRegistry.matchAll(/\.path = "(\/docs\/[^"]+)"[^\n]*\.sections = &\.\{\n([\s\S]*?)\n        \} \},/g)];
assert.equal(docsEntries.length, manifest.docs);
assert.deepEqual(new Set(docsEntries.map(match => match[1])), new Set(manifest.routes.filter(path => path.startsWith("/docs/"))));
assert.equal(new Set(docsEntries.map(match => match[1])).size, docsEntries.length);
for (const [, path, sectionList] of docsEntries) {
  const content = fs.readFileSync("src/presentation/content/docs--" + path.slice("/docs/".length) + ".html", "utf8");
  const ids = [...content.matchAll(/<h2 id="([^"]+)">/g)].map(match => match[1]);
  const toc = [...sectionList.matchAll(/initComptime\("#([^"]+)"\)/g)].map(match => match[1]);
  assert.equal(new Set(ids).size, ids.length, path + " heading IDs unique");
  assert.deepEqual(toc, ids, path + " section links match source headings");
  assert.equal((content.match(/<h1\b/g) || []).length, 1, path + " one H1");
  assert(!content.includes('class="sidebar"'), path + " no duplicated sidebar");
}
console.log("PASS: " + docsEntries.length + " documentation articles, shared navigation and exact TOC anchors");
