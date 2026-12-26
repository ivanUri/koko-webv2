/* Progressive enhancements: all content and navigation remain SSR without JS. */
"use strict";
(() => {
  const $ = (selector, root = document) => root.querySelector(selector);
  const $$ = (selector, root = document) => Array.from(root.querySelectorAll(selector));
  const el = (tag, text, cls) => {
    const node = document.createElement(tag);
    if (text !== undefined) node.textContent = text;
    if (cls) node.className = cls;
    return node;
  };
  const button = (text, action) => {
    const node = el("button", text);
    node.type = "button";
    node.addEventListener("click", action);
    return node;
  };
  const reduced = matchMedia("(prefers-reduced-motion: reduce)");
  const path = location.pathname.replace(/\/$/, "") || "/";
  const current = (href) => href === path ||
    (["/blog", "/docs"].includes(href) && path.startsWith(href + "/")) ||
    (href === "/ecosystem" && path.startsWith("/projects/"));
  for (const link of $$(".site-nav a, .sidebar a, .category-pills a")) {
    if (current(link.getAttribute("href"))) link.setAttribute("aria-current", "page");
  }
  const mobile = $(".mobile-menu");
  if (mobile) {
    mobile.addEventListener("click", (event) => {
      if (event.target.closest("a")) mobile.open = false;
    });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && mobile.open) {
        mobile.open = false;
        $("summary", mobile).focus();
      }
    });
  }
  const header = $(".site-header");
  const scroll = () => header?.classList.toggle("is-scrolled", scrollY > 20);
  scroll();
  addEventListener("scroll", scroll, { passive: true });

  // Project section links are real anchors; enhance the active location on scroll.
  const projectSections = Array.from(document.querySelectorAll(".core-section-nav a, .kw-section-nav a, .kb-section-nav a, .idl-section-nav a, .v8-section-nav a"));
  if (projectSections.length) {
    const sections = projectSections.map(link => document.getElementById(link.hash.slice(1)));
    let pending = false;
    const sync = () => {
      pending = false;
      const threshold = ($(".site-header")?.offsetHeight || 0) + ($(".core-section-nav, .kw-section-nav, .kb-section-nav, .idl-section-nav, .v8-section-nav")?.offsetHeight || 0) + 16;
      let active = 0;
      for (let i = 0; i < sections.length; i++) {
        if (sections[i] && sections[i].getBoundingClientRect().top <= threshold) active = i;
      }
      if (scrollY > 0 && scrollY + innerHeight >= document.documentElement.scrollHeight - 2) active = sections.length - 1;
      projectSections.forEach((link, i) => {
        if (i === active) link.setAttribute("aria-current", "location");
        else link.removeAttribute("aria-current");
      });
    };
    const schedule = () => {
      if (!pending) { pending = true; requestAnimationFrame(sync); }
    };
    addEventListener("scroll", schedule, { passive: true });
    addEventListener("resize", schedule);
    addEventListener("hashchange", schedule);
    sync();
  }

  // Full-bleed ASCII wave surface, with bounded frame rate and no offscreen animation.
  const canvas = $(".hero-wave");
  if (canvas) {
    const ctx = canvas.getContext("2d");
    if (ctx) {
      const cols = 120, rows = 40;
      canvas.width = cols * 8; canvas.height = rows * 12;
      let visible = true, frame = 0, previous = 0;
      const palette = Array.from({ length: 24 }, (_, i) => {
        const n = i / 23;
        return `oklch(${.48 + n * .28} 0.15 170 / ${.24 + n * .68})`;
      });
      const draw = (time) => {
        ctx.clearRect(0, 0, canvas.width, canvas.height);
        ctx.font = "11px KokoMono, monospace";
        for (let row = 0; row < 24; row++) {
          const depth = row / 23;
          for (let col = 0; col < cols; col++) {
            const x = col / (cols - 1);
            const edge = Math.pow(Math.abs(x - .5) * 2, 1.4);
            const wave = Math.sin(x * 11 + time * .5 + depth * 3) * 25
              + Math.cos(x * 19 - time * .4 + depth * 2) * 14;
            const y = canvas.height * (.56 + depth * .35 - edge * .30)
              + wave * (1 - depth * .45);
            const intensity = Math.max(0, Math.min(23, Math.round((1 - depth * .65) * (10 + edge * 9 + Math.sin(x * 11 + time * .5) * 4))));
            ctx.fillStyle = palette[intensity];
            ctx.fillText((row + col) % 7 === 0 ? "+" : "·", col * 8, y);
          }
        }
      };
      const tick = (now) => {
        frame = 0;
        if (!visible || document.hidden || reduced.matches) return;
        if (now - previous >= 33) { draw(now / 1000 * 1.8); previous = now; }
        frame = requestAnimationFrame(tick);
      };
      const update = () => {
        if (frame) cancelAnimationFrame(frame);
        frame = 0;
        draw(0);
        if (visible && !document.hidden && !reduced.matches) frame = requestAnimationFrame(tick);
      };
      if ("IntersectionObserver" in window) new IntersectionObserver(([entry]) => {
        visible = entry.isIntersecting; update();
      }).observe(canvas);
      reduced.addEventListener("change", update);
      document.addEventListener("visibilitychange", update);
      update();
    }
  }

  function addCopy(container, code) {
    if (!navigator.clipboard?.writeText) return;
    const copy = button("Copy", async () => {
      try {
        await navigator.clipboard.writeText(code());
        copy.textContent = "Copied";
      } catch { copy.textContent = "Copy failed"; }
      setTimeout(() => { copy.textContent = "Copy"; }, 1800);
    });
    copy.className = "code-copy";
    if (container.classList.contains("window-bar")) container.append(copy);
    else container.prepend(copy);
  }
  const steps = $$(".steps button");
  const stepPanel = $("#how-it-works .code-window");
  if (steps.length === 3 && stepPanel) {
    const examples = [
      ["terminal", 'git clone https://github.com/ivanUri/koko-core\ncd koko-core\nzig build'],
      ["terminal", 'zig build run -- serve \\\n  --host 127.0.0.1 \\\n  --port 9222'],
      ["quickstart.ts", 'import { Browser } from "koko-sdk";\n\nconst browser = await Browser.connect(\n  "http://127.0.0.1:9222"\n);\nconst page = await browser.newPage();\nawait page.goto("https://example.com");']
    ];
    let active = 0, manual = false, timer;
    const select = (index) => {
      active = index;
      steps.forEach((step, i) => {
        step.classList.toggle("active", i === index);
        step.setAttribute("aria-pressed", String(i === index));
      });
      $(".window-bar span", stepPanel).textContent = examples[index][0];
      $("code", stepPanel).textContent = examples[index][1];
    };
    steps.forEach((step, index) => {
      const activate = () => { manual = true; clearInterval(timer); select(index); };
      step.addEventListener("click", activate);
    });
    select(0);
    const start = () => {
      clearInterval(timer);
      if (!manual && !reduced.matches && !document.hidden)
        timer = setInterval(() => select((active + 1) % steps.length), 4000);
    };
    if ("IntersectionObserver" in window) new IntersectionObserver(([entry]) => {
      if (entry.isIntersecting) start(); else clearInterval(timer);
    }).observe(stepPanel);
    reduced.addEventListener("change", () => { if (reduced.matches) clearInterval(timer); });
    document.addEventListener("visibilitychange", () => { if (document.hidden) clearInterval(timer); });
    addCopy($(".window-bar", stepPanel), () => examples[active][1]);
  }
  const sdk = $(".sdk-window");
  if (sdk) {
    const zigCode = $("code", sdk);
    const zigTokens = Array.from(zigCode.childNodes, node => node.cloneNode(true));
    const examples = [
      ["main.zig", $("code", sdk).textContent, "KokoW · Route definition"],
      ["Connect", 'import { Browser } from "koko-sdk";\n\nconst browser = await Browser.connect(\n  "http://127.0.0.1:9222"\n);\nconst page = await browser.newPage();'],
      ["Agent", 'const md = await page.markdown();\nconst tree = await page.semanticTree({\n  format: "text", maxDepth: 4\n});\nconst [search] = await page.findElement({\n  role: "combobox", name: "search"\n});\nawait page.node(search.backendNodeId!).fill("Koko");'],
      ["Launch", 'const launched = await Browser.launch({\n  profile: "my-local-profile"\n});\nconst page = await launched.browser.newPage();\nawait page.goto("https://example.com");\nawait launched.close();']
    ];
    const bar = $(".window-bar", sdk);
    bar.replaceChildren();
    let active = 0;
    const tabs = examples.map(([label], index) => button(label, () => select(index)));
    function select(index) {
      active = index;
      tabs.forEach((tab, i) => tab.setAttribute("aria-pressed", String(i === active)));
      if (index === 0) zigCode.replaceChildren(...zigTokens.map(node => node.cloneNode(true)));
      else zigCode.textContent = examples[index][1];
      $(".code-status", sdk).textContent = examples[index][2] || "$ npm install koko-sdk";
    }
    bar.append(...tabs);
    addCopy(bar, () => examples[active][1]);
    select(0);
  }

  // Native documentation navigation, search and section highlighting.
  const docs = $(".docs-shell");
  if (docs) {
    const navigation = $(".docs-navigation", docs);
    const searchBox = $(".docs-search", docs);
    const search = $("input", searchBox);
    const searchEmpty = $(".docs-search-empty", searchBox);
    const groups = $$(".docs-nav-group", docs);
    const rows = $$(".docs-index-group .docs-row", docs);
    const resultSection = $(".docs-global-results", docs);
    const resultLinks = $$(".docs-search-result", docs);
    const rowGroups = $$(".docs-index-group", docs);
    const mobileDocs = matchMedia("(max-width:850px)");
    const adapt = () => { navigation.open = !mobileDocs.matches; };
    mobileDocs.addEventListener("change", adapt);
    adapt();
    searchBox.hidden = false;

    function filterDocs() {
      const tokens = search.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
      const matches = link => {
        const text = (link.textContent + " " + (link.dataset.description || "")).toLowerCase();
        return tokens.every(token => text.includes(token));
      };
      let count = 0;
      for (const group of groups) {
        const links = $$(".docs-nav-link", group);
        for (const link of links) {
          link.hidden = !matches(link);
          if (!link.hidden) count++;
        }
        group.hidden = links.every(link => link.hidden);
      }
      for (const row of rows) row.parentElement.hidden = !matches(row);
      for (const group of rowGroups) group.hidden = $$("li", group).every(item => item.hidden);
      let resultCount = 0;
      for (const link of resultLinks) {
        link.parentElement.hidden = tokens.length === 0 || !matches(link);
        if (!link.parentElement.hidden) resultCount++;
      }
      if (resultSection) resultSection.hidden = resultCount === 0;
      searchEmpty.hidden = count + resultCount !== 0;
    }
    search.addEventListener("input", filterDocs);
    document.addEventListener("keydown", event => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") {
        event.preventDefault(); navigation.open = true; search.focus();
      } else if (event.key === "Escape" && document.activeElement === search) {
        search.value = ""; filterDocs(); search.blur();
      }
    });
    const install = $(".docs-install", docs);
    if (install) addCopy(install, () => $("code", install).textContent);

    const sections = $$(".docs-toc nav a", docs).map(link => ({
      link, heading: document.getElementById(link.getAttribute("href").slice(1)),
    })).filter(item => item.heading);
    if (sections.length) {
      let scheduled = false;
      const highlightSection = () => {
        scheduled = false;
        const visible = sections.filter(item => !item.heading.closest("[hidden]"));
        let active = visible[0];
        for (const item of visible) {
          if (item.heading.getBoundingClientRect().top <= 130) active = item;
        }
        for (const item of sections) {
          if (item === active) item.link.setAttribute("aria-current", "location");
          else item.link.removeAttribute("aria-current");
        }
      };
      const schedule = () => {
        if (!scheduled) { scheduled = true; requestAnimationFrame(highlightSection); }
      };
      addEventListener("scroll", schedule, { passive: true });
      addEventListener("hashchange", schedule);
      search.addEventListener("input", schedule);
      highlightSection();
    }
  }
  // Article navigation is server-rendered; enhance the active section and copy link.
  const journalDetail = $(".journal-detail");
  if (journalDetail) {
    const links = $(".journal-detail-toc a, .journal-mobile-toc a", journalDetail);
    const sections = $(".journal-article h2[id]", journalDetail);
    let scheduled = false;
    const sync = () => {
      scheduled = false;
      const threshold = (header?.offsetHeight || 0) + 24;
      let active = sections[0];
      for (const heading of sections) {
        if (heading.getBoundingClientRect().top <= threshold) active = heading;
      }
      for (const link of links) {
        if (active && link.getAttribute("href") === "#" + active.id) link.setAttribute("aria-current", "location");
        else link.removeAttribute("aria-current");
      }
    };
    const schedule = () => {
      if (!scheduled) { scheduled = true; requestAnimationFrame(sync); }
    };
    addEventListener("scroll", schedule, { passive: true });
    addEventListener("resize", schedule);
    addEventListener("hashchange", schedule);
    sync();
    const mobileToc = $(".journal-mobile-toc", journalDetail);
    mobileToc?.addEventListener("click", event => {
      if (event.target.closest("a")) mobileToc.open = false;
    });
    const copy = $(".journal-copy-link", journalDetail);
    const status = $(".journal-copy-status", journalDetail);
    if (copy && navigator.clipboard?.writeText) {
      copy.hidden = false;
      let timeout;
      copy.addEventListener("click", async () => {
        try {
          const url = new URL(location.href);
          url.hash = "";
          url.search = "";
          await navigator.clipboard.writeText(url.href);
          copy.textContent = "Copied!";
          status.textContent = "Article link copied.";
        } catch {
          copy.textContent = "Copy failed";
          status.textContent = "Could not copy the article link.";
        }
        clearTimeout(timeout);
        timeout = setTimeout(() => { copy.textContent = "▢ Copy link"; status.textContent = ""; }, 2200);
      });
    }
  }
  for (const pre of $(".blog-content pre")) addCopy(pre, () => $("code", pre)?.textContent ?? pre.textContent.replace(/^Copy(?:ied)?/, ""));
  // Avoid duplicated source markdown H1 immediately following the article header.
  for (const article of $$(".blog-content")) {
    const headings = $$("h1", article);
    if (headings.length > 1 && headings[0].textContent === headings[1].textContent) headings[1].remove();
  }

  if (path === "/compatibility") {
    const main = $("#main");
    const groups = $$("details", main);
    const rows = groups.flatMap(group => {
      const category = $("summary", group).textContent.replace(/\s*\(\d+\)$/, "");
      return $$("tbody tr", group).map(row => {
        const values = $$("td", row).map(c => c.textContent);
        return { values, category, iface: values[0].split(".")[0] };
      });
    });
    if (rows.length) {
      const metricsTable = $(".table-wrap", main);
      const metrics = Object.fromEntries($$("tbody tr", metricsTable).map(row => [row.cells[0].textContent, Number(row.cells[1].textContent)]));
      const metricsGrid = el("div", undefined, "dashboard-metrics");
      const metric = (label, value) => {
        const card = el("div", undefined, "dashboard-metric");
        card.append(el("span", label), el("strong", String(value)));
        return card;
      };
      metricsGrid.append(
        metric("Source coverage", metrics.comparable ? (100 * metrics.presence / metrics.comparable).toFixed(2) + "%" : "—"),
        metric("Expected APIs", metrics.expected), metric("Present", metrics.presence),
        metric("Missing", rows.filter(r => r.values[2] === "MISSING").length),
        metric("Behavior verified", metrics.behaviorVerified)
      );
      const categoryGrid = el("div", undefined, "coverage-grid");
      for (const group of groups) {
        const name = $("summary", group).textContent.replace(/\s*\(\d+\)$/, "");
        const subset = rows.filter(r => r.category === name);
        // Presence comes from the inventory; not inferred from behavior verification.
        const present = subset.filter(r => ["IMPLEMENTED_UNVERIFIED", "PARTIAL", "STUB", "VERIFIED"].includes(r.values[2])).length;
        const card = el("div", undefined, "coverage-card");
        const progress = el("progress"); progress.max = subset.length; progress.value = present;
        progress.setAttribute("aria-label", name + " inventory presence");
        card.append(el("span", name + " · " + present + "/" + subset.length), progress);
        categoryGrid.append(card);
      }
      metricsTable.before(metricsGrid);
      metricsTable.hidden = true;
      groups[0].before(categoryGrid);
      const labels = { IMPLEMENTED_UNVERIFIED: "Implemented · unverified", MISSING: "Missing", PARTIAL: "Partial", STUB: "Stub", VERIFIED: "Verified" };
      const controls = el("div", undefined, "filter-controls");
      const field = (label, input) => {
        const wrap = el("label", label); wrap.append(input); controls.append(wrap); return input;
      };
      const search = field("Search API", el("input"));
      search.type = "search"; search.placeholder = "Document.querySelector";
      const dropdown = (name, options, map = {}) => {
        const select = field(name, el("select"));
        select.append(new Option("All", ""));
        for (const value of [...new Set(options)].sort()) select.append(new Option(map[value] || value, value));
        return select;
      };
      const status = dropdown("Status", rows.map(r => r.values[2]), labels);
      const category = dropdown("Category", rows.map(r => r.category));
      const iface = dropdown("Interface", rows.map(r => r.iface));
      const paging = el("div", undefined, "dash-pagination");
      const count = el("span"); count.setAttribute("aria-live", "polite");
      const pageLabel = el("span");
      let page = 0;
      const prev = button("Previous", () => { page--; render(); });
      const next = button("Next", () => { page++; render(); });
      const reset = button("Reset filters", () => {
        search.value = status.value = category.value = iface.value = ""; page = 0; render();
      });
      paging.append(count, reset, el("span", "", "pagination-spacer"), prev, pageLabel, next);
      const wrap = el("div", undefined, "dashboard-table");
      const table = el("table"), head = table.createTHead().insertRow(), body = table.createTBody();
      for (const name of ["API", "Kind / category", "Status", "Behavior", "Binding", "Coverage"]) head.append(el("th", name));
      wrap.append(table);
      function render() {
        const query = search.value.trim().toLowerCase();
        const filtered = rows.filter(r => (!status.value || r.values[2] === status.value) &&
          (!category.value || r.category === category.value) && (!iface.value || r.iface === iface.value) &&
          (!query || [r.values[0], r.values[1], r.iface].join(" ").toLowerCase().includes(query)));
        const pages = Math.max(1, Math.ceil(filtered.length / 50));
        page = Math.max(0, Math.min(page, pages - 1));
        body.replaceChildren();
        for (const row of filtered.slice(page * 50, page * 50 + 50)) {
          const tr = body.insertRow();
          const [name, kind, state, behavior, binding, coverage] = row.values;
          for (const value of [name, kind + " / " + row.category, labels[state] || state, behavior, binding, coverage]) tr.insertCell().textContent = value;
          tr.cells[2].className = "status-" + state.toLowerCase();
        }
        if (!filtered.length) { const cell = body.insertRow().insertCell(); cell.colSpan = 6; cell.textContent = "No matching APIs."; }
        count.textContent = filtered.length + " matching APIs";
        pageLabel.textContent = "Page " + (page + 1) + " of " + pages;
        prev.disabled = page === 0; next.disabled = page + 1 >= pages;
      }
      for (const input of [search, status, category, iface]) input.addEventListener(input === search ? "input" : "change", () => { page = 0; render(); });
      groups[0].before(controls, paging, wrap);
      groups.forEach(group => { group.hidden = true; });
      render();
    }
  }

  if (path === "/benchmarks") {
    const main = $("#main"), tables = $$("table", main);
    if (tables.length) {
      const tabs = el("div", undefined, "filter-tabs");
      const patterns = [
        ["Overview", null], ["Latency", /navigation|DOMContentLoaded/i],
        ["Resources", /RSS|CPU|process|thread/i],
        ["Content & network", /HTTP|response|HTML|text|DOM elements/i]
      ];
      const buttons = patterns.map(([name], i) => button(name, () => select(i)));
      const workloads = tables.map(table => ({
        table, wrapper: table.closest(".table-wrap"),
        heading: table.closest(".table-wrap").previousElementSibling
      }));
      const workload = el("select");
      workload.setAttribute("aria-label", "Benchmark workload");
      workload.append(new Option("All workloads", ""));
      workloads.forEach((item, index) => workload.append(new Option(item.heading.textContent, String(index))));
      let active = 0;
      workload.addEventListener("change", () => select(active));
      const methodology = el("a", "Methodology"); methodology.href = "/docs/methodology";
      function select(index) {
        active = index;
        workloads.forEach((item, i) => {
          item.wrapper.hidden = item.heading.hidden = workload.value !== "" && Number(workload.value) !== i;
        });
        buttons.forEach((b, i) => b.setAttribute("aria-pressed", String(i === index)));
        for (const table of tables) for (const row of $$("tbody tr", table)) {
          row.hidden = !!patterns[index][1] && !patterns[index][1].test(row.cells[3]?.textContent || "");
        }
      }
      tabs.append(...buttons, workload, methodology); workloads[0].heading.before(tabs); select(0);
    }
  }

  // V1 category navigation, preserved without relying on the blog card layout.
  if (path === "/blog" || path.startsWith("/blog/category/")) {
    const categories = [
      ["All", "/blog"], ["Bug Stories", "/blog/category/bug-stories"], ["Captcha & Detection", "/blog/category/captcha-detection"],
      ["Fingerprint", "/blog/category/fingerprint"], ["Performance", "/blog/category/performance"], ["SDK", "/blog/category/sdk"],
      ["Browser Engine", "/blog/category/browser-engine"], ["Automation", "/blog/category/automation"], ["Research", "/blog/category/research"], ["Dev Story", "/blog/category/dev-story"]
    ];
    const pills = el("div", undefined, "category-pills");
    for (const [name, href] of categories) {
      const link = el("a", name); link.href = href;
      if (href === path) link.setAttribute("aria-current", "page");
      pills.append(link);
    }
    $("#main .lead")?.after(pills);
  }
})();
