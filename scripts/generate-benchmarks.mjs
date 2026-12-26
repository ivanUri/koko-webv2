// Deterministic, dependency-free release-time HTML builder. Node is not required at runtime.
import assert from "node:assert/strict";
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
const check = process.argv.includes("--check");
const read = path => JSON.parse(readFileSync(path, "utf8"));
const catalog = read("benchmarks/catalog.json");
const data = read("benchmarks/runs.json");
assert.equal(data.schema_version, 1);
const projects = new Map(catalog.map(project => [project.slug, project]));
assert.equal(projects.size, catalog.length, "duplicate project slug");
const projectSource = readFileSync("src/domain/projects.zig", "utf8");
const knownSlugs = [...projectSource.matchAll(/\.slug = "([^"]+)"/g)].map(match => match[1]);
assert.deepEqual(new Set(projects.keys()), new Set(knownSlugs), "benchmark and ecosystem registries must match");
const slug = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
for (const p of catalog) {
  assert.match(p.slug, slug);
  for (const key of ["name", "group", "description", "icon"]) assert(p[key]?.trim(), key);
}
const runIds = new Set();
for (const run of data.runs) {
  assert.match(run.id, slug);
  assert(!runIds.has(run.id), "duplicate run id"); runIds.add(run.id);
  assert(projects.has(run.project), "unknown project");
  assert(run.suite?.trim() && run.build?.trim() && run.notes?.trim());
  assert(Number.isFinite(Date.parse(run.captured_at)));
  assert.match(run.revision, /^[a-f0-9]{7,64}$/);
  assert.equal(typeof run.dirty_worktree, "boolean");
  assert(["historical", "published"].includes(run.status));
  assert.equal(new URL(run.source).protocol, "https:");
  assert(run.environment === null || typeof run.environment === "string");
  assert(Array.isArray(run.workloads) && run.workloads.length);
  assert.equal(new Set(run.workloads.map(w => w.name)).size, run.workloads.length);
  for (const workload of run.workloads) {
    assert(workload.name?.trim() && workload.rows.length);
    for (const row of workload.rows) {
      for (const k of ["series", "metric", "unit"]) assert(row[k]?.trim(), k);
      assert(Number.isInteger(row.attempts) && row.attempts > 0);
      assert(Number.isInteger(row.successes) && row.successes >= 0 && row.successes <= row.attempts);
      for (const k of ["mean", "p50", "p95", "p99"]) assert(row[k] === null || Number.isFinite(row[k]), "invalid statistic");
    }
  }
  for (const metric of run.preview_metrics ?? []) {
    assert(metric.label?.trim() && metric.metric?.trim() && metric.unit?.trim());
    assert(["lower", "higher"].includes(metric.direction));
  }
}
const runs = [...data.runs].sort((a,b) => Date.parse(b.captured_at)-Date.parse(a.captured_at) || a.id.localeCompare(b.id));
const forProject = p => runs.filter(r => r.project === p.slug);
const esc = value => String(value ?? "").replace(/[&<>"']/g, ch => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[ch]));
const date = v => new Intl.DateTimeFormat("en-US",{month:"short",day:"numeric",year:"numeric",timeZone:"UTC"}).format(new Date(v));
const num = v => v === null ? "—" : new Intl.NumberFormat("en-US",{maximumFractionDigits:2}).format(v);
const pathOf = p => "/benchmarks/"+p.slug;
const reportHref = run => "/benchmarks/"+run.project+"#"+run.id;
const state = run => run.status === "historical" ? "Historical snapshot" : "Published";
const badge = (run, short=false) => '<span class="bench-status'+(run ? ' bench-'+run.status : '')+'">'+esc(run ? (short && run.status==="historical" ? "Historical" : state(run)) : "Awaiting import")+'</span>';
const link = (path, label, active) => '<a href="'+esc(path)+'"'+(active?' aria-current="page"':'')+'>'+esc(label)+'</a>';
const groups = [...new Set(catalog.map(p=>p.group))];
const sidebar = active => '<aside class="bench-sidebar"><div class="bench-sidebar-inner"><nav aria-label="Benchmark suites"><p class="bench-nav-title">Benchmark suites</p>'+link("/benchmarks","Overview",active==="overview")+groups.map(group=>'<p class="bench-nav-group">'+esc(group)+'</p><ul>'+catalog.filter(p=>p.group===group).map(p=>'<li>'+link(pathOf(p),p.name,active===p.slug)+'</li>').join("")+'</ul>').join("")+'<div class="bench-nav-method">'+link("/benchmarks/methodology","Methodology & data format",active==="methodology")+'</div></nav></div></aside>';
const layout = (active,title,subtitle,body) => '<section class="bench-hub" aria-labelledby="bench-title"><div class="bench-intro"><div><h1 id="bench-title">'+esc(title)+'<span>.</span></h1><p>'+esc(subtitle)+'</p></div>'+ (active==="methodology"?'<a href="/benchmarks">All benchmarks →</a>':'<a href="/benchmarks/methodology">Methodology →</a>')+'</div><div class="bench-layout">'+sidebar(active)+'<div class="bench-main">'+body+'</div></div></section>\n';
const icon = p => '<span class="bench-icon" aria-hidden="true">'+esc(p.icon)+'</span>';
const card = p => '<a class="bench-card" href="'+pathOf(p)+'"><div class="bench-card-heading">'+icon(p)+'<h3>'+esc(p.name)+'</h3></div><p>'+esc(p.description)+'</p>'+badge(forProject(p)[0])+'</a>';
const row = p => '<li><a class="bench-suite-row" href="'+pathOf(p)+'">'+icon(p)+'<span class="bench-suite-name">'+esc(p.name)+'</span><span class="bench-suite-description">'+esc(p.description)+'</span>'+badge(forProject(p)[0])+'<span aria-hidden="true">→</span></a></li>';
function runTable(items) {
  if (!items.length) return '<p class="bench-empty">No benchmark runs have been imported yet.</p>';
  return '<div class="bench-table-wrap"><table><thead><tr><th>Project</th><th>Suite</th><th>Captured</th><th>Build</th><th>Status</th><th>Action</th></tr></thead><tbody>'+items.map(run=>'<tr><th scope="row">'+esc(projects.get(run.project).name)+'</th><td>'+esc(run.suite)+'</td><td><time datetime="'+esc(run.captured_at)+'">'+date(run.captured_at)+'</time></td><td class="bench-mono">'+esc(run.build)+'</td><td>'+badge(run,true)+'</td><td><a href="'+reportHref(run)+'">View run →</a></td></tr>').join("")+'</tbody></table></div>';
}
function chart(workload, metric) {
  const rows = workload.rows.filter(r=>r.metric===metric.metric && r.unit===metric.unit && r.mean!==null && r.mean>=0);
  if (!rows.length) return "";
  const factor = metric.unit==="bytes"?1048576:1;
  const unit = metric.unit==="bytes"?"MiB":metric.unit;
  const maximum = Math.max(1/factor,...rows.map(r=>r.mean/factor));
  return '<section class="bench-chart"><h3>'+esc(metric.label)+' · '+esc(unit)+'</h3><p>'+ (metric.direction==="lower"?"Lower is better":"Higher is better")+'</p>'+rows.map((r,i)=>{
    const value=r.mean/factor;
    const formatted=factor===1?num(value):new Intl.NumberFormat("en-US",{minimumFractionDigits:1,maximumFractionDigits:1}).format(value);
    return '<div class="bench-bar-row"><span>'+esc(r.series)+'</span><meter class="bench-meter'+(i===0?' bench-primary-meter':'')+'" min="0" max="'+maximum+'" value="'+value+'" aria-label="'+esc(r.series+' '+metric.label+' '+formatted+' '+unit)+'"></meter><span class="bench-value">'+formatted+' '+esc(unit)+'</span></div>';
  }).join("")+'</section>';
}
function preview(run, overview=false) {
  const previews=run.workloads.map((w,i)=>({w,i,charts:(run.preview_metrics??[]).map(metric=>chart(w,metric)).join("")})).filter(v=>v.charts);
  if(!previews.length) return "";
  const attempts = new Set(run.workloads.flatMap(w => w.rows.map(r => r.attempts)));
  const sampleNote = attempts.size === 1 ? " · "+[...attempts][0]+" attempts per series" : "";
  return '<section class="bench-preview" data-bench-preview><div class="bench-section-heading"><h2>'+esc(projects.get(run.project).name+" · "+run.suite)+'</h2><label class="bench-workload-control" hidden>Workload <select data-bench-workload>'+previews.map(({w,i})=>'<option value="'+i+'">'+esc(w.name)+'</option>').join("")+'</select></label></div><p class="bench-run-meta">'+badge(run)+' <span>Revision '+esc(run.revision.slice(0,7))+' · '+esc(run.build)+sampleNote+(run.dirty_worktree?' · dirty worktree':' · clean worktree')+'</span></p><div class="bench-chart-panel">'+previews.map(({w,i,charts})=>'<div class="bench-workload" data-bench-workload-panel="'+i+'"><h3 class="bench-workload-name">'+esc(w.name)+'</h3><div class="bench-charts">'+charts+'</div></div>').join("")+'<div class="bench-chart-note"><span>'+esc(run.notes)+'</span>'+(overview?'<a href="'+reportHref(run)+'">Open full report →</a>':'')+'</div></div></section>';
}
function fullReport(run) {
  const categories = ["All","Latency","Resources","Content & network"];
  return '<section class="bench-report" id="'+esc(run.id)+'" data-bench-report><h2>'+esc(run.suite)+'</h2><div class="bench-run-info"><div>'+badge(run)+'</div><dl><div><dt>Captured</dt><dd><time datetime="'+esc(run.captured_at)+'">'+esc(run.captured_at)+'</time></dd></div><div><dt>Revision</dt><dd class="bench-mono">'+esc(run.revision)+'</dd></div><div><dt>Build</dt><dd>'+esc(run.build)+'</dd></div><div><dt>Worktree</dt><dd>'+(run.dirty_worktree?'Dirty':'Clean')+'</dd></div><div><dt>Environment</dt><dd>'+esc(run.environment??"Not recorded in archived source")+'</dd></div></dl><a href="'+esc(run.source)+'">Benchmark source ↗</a></div>'+preview(run)+'<div class="bench-section-heading"><h3>Detailed measurements</h3></div><div class="bench-filters" hidden><div class="filter-tabs" role="group" aria-label="Metric category">'+categories.map((c,i)=>'<button type="button" data-metric-filter="'+i+'" aria-pressed="'+(i===0)+'">'+esc(c)+'</button>').join("")+'</div><label>Workload <select data-report-workload><option value="">All workloads</option>'+run.workloads.map((w,i)=>'<option value="'+i+'">'+esc(w.name)+'</option>').join("")+'</select></label></div>'+run.workloads.map((w,i)=>'<section class="bench-workload-report" data-report-panel="'+i+'"><h3>'+esc(w.name)+'</h3><div class="bench-table-wrap"><table><thead><tr>'+["Runtime","Successes","Attempts","Metric","Unit","Mean","p50","p95","p99"].map(t=>'<th scope="col">'+t+'</th>').join("")+'</tr></thead><tbody>'+w.rows.map(r=>'<tr data-bench-metric="'+esc(r.metric)+'"><td>'+esc(r.series)+'</td><td>'+r.successes+'</td><td>'+r.attempts+'</td><td>'+esc(r.metric)+'</td><td>'+esc(r.unit)+'</td>'+["mean","p50","p95","p99"].map(k=>'<td class="bench-mono">'+num(r[k])+'</td>').join("")+'</tr>').join("")+'</tbody></table></div></section>').join("")+'</section>';
}
const files = new Map();
const latest=runs[0];
files.set("src/presentation/content/benchmarks.html",layout("overview","Benchmarks","Reproducible performance measurements across the Koko ecosystem.",'<section><div class="bench-section-heading"><h2>Project benchmark suites</h2><a href="#more-suites">Browse by project</a></div><div class="bench-cards">'+catalog.filter(p=>p.flagship).map(card).join("")+'</div></section><section class="bench-runs"><h2>Published benchmark runs</h2>'+runTable(runs)+'</section>'+(latest?preview(latest,true):'')+'<section id="more-suites" class="bench-more"><h2>More benchmark suites</h2><ul>'+catalog.filter(p=>!p.flagship).map(row).join("")+'</ul></section>'));
for (const p of catalog) {
  const own=forProject(p);
  const body=own.length?'<section class="bench-runs"><h2>Published benchmark runs</h2>'+runTable(own)+'</section>'+own.map(fullReport).join(""):'<section class="bench-pending"><h2>Awaiting benchmark import</h2><p>No measured results for this project have been imported into the website. Published runs will appear here when a validated JSON report is added.</p><h3>Planned measurements</h3><p>'+esc(p.description)+'</p><a href="/benchmarks/methodology">View methodology & data format →</a></section>';
  files.set("src/presentation/content/benchmarks/"+p.slug+".html",layout(p.slug,p.name+" benchmarks",p.description,body));
}
const methodology='<section class="bench-methodology"><h2>Reproducible runs</h2><p>Each report belongs to one project and one workload. Compare results only when workload, hardware, operating system, runtime configuration, compiler mode and measurement procedure are compatible. The website never substitutes estimates for missing data.</p><h3>Required provenance</h3><ul><li>Capture timestamp, revision, release/build profile and dirty worktree flag.</li><li>Hardware, OS, toolchain, concurrency, warmup and sample count where recorded.</li><li>Runtime or implementation, workload, metric, unit, attempts and successful attempts.</li><li>Mean, p50, p95 and p99; use null for unavailable statistics.</li></ul><h3>Import format</h3><p>Reports use version 1 of the JSON format in <a href="https://github.com/ivanUri/koko-webv2/tree/main/benchmarks">benchmarks/</a>. Add a run with a unique ID, project slug, workload rows, source link and optional preview metrics, then run <code>node scripts/generate-benchmarks.mjs</code> and rebuild the native website.</p><h3>Historical data</h3><p>Archived reports are marked as historical; unknown environment details stay unknown. They are not evidence of current HEAD performance or an SLA.</p><p><a href="/docs/methodology">Core-specific methodology and limitations →</a> · <a href="/docs/reproduce">Reproduce Core benchmarks →</a></p></section>';
files.set("src/presentation/content/benchmarks/methodology.html",layout("methodology","Benchmark methodology","Data provenance, comparable workloads and report format.",methodology));
const entries=[{path:"/benchmarks",title:"Benchmarks | Koko",description:"Reproducible performance measurements across Koko Core, KokoW, KokoB, Koko IDL and the wider ecosystem.",indexable:true,file:"benchmarks.html"},...catalog.map(p=>({path:pathOf(p),title:p.name+" benchmarks | Koko",description:p.description+". "+(forProject(p).length?"Published benchmark runs and measured results.":"Benchmark results awaiting import."),indexable:forProject(p).length>0,file:"benchmarks/"+p.slug+".html"})),{path:"/benchmarks/methodology",title:"Benchmark methodology | Koko",description:"Benchmark data format, measurement provenance, reproducibility and comparison limitations.",indexable:true,file:"benchmarks/methodology.html"}];
const q=JSON.stringify;
files.set("src/presentation/benchmark_index.zig",'// Generated by scripts/generate-benchmarks.mjs; do not edit.\nconst std = @import("std");\npub const Entry = struct { path: []const u8, title: []const u8, description: []const u8, indexable: bool, body: []const u8 };\npub const all = [_]Entry{\n'+entries.map(e=>'    .{ .path = '+q(e.path)+', .title = '+q(e.title)+', .description = '+q(e.description)+', .indexable = '+e.indexable+', .body = @embedFile('+q("content/"+e.file)+') },').join("\n")+'\n};\npub fn find(path: []const u8) ?Entry {\n    for (all) |entry| {\n        if (std.mem.eql(u8, entry.path, path)) return entry;\n    }\n    return null;\n}\n');
for (const [path,content] of files) {
  if (check) assert.equal(readFileSync(path,"utf8"),content,path+" is stale; regenerate benchmarks");
  else {mkdirSync(dirname(path),{recursive:true});writeFileSync(path,content);}
}
console.log("PASS: "+catalog.length+" project suites, "+runs.length+" benchmark runs, "+files.size+" generated files");
