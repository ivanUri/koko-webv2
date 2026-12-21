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
assert.equal(manifest.docs,26);assert.equal(manifest.posts,5);assert.equal(manifest.categories,9);
console.log(`PASS: ${manifest.routes.length} page URLs, embedded content, both exact V1 stylesheets`);
