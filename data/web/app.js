/* holotext — renderer. Talks to the Qt side through a QWebChannel object named "bridge". */
(function () {
  "use strict";

  const $ = (sel, root = document) => root.querySelector(sel);
  const docEl = $("#doc");
  const welcomeEl = $("#welcome");
  const progressEl = $("#progress");
  const toastEl = $("#toast");

  let bridge = null;
  let theme = "dark";
  let generation = 0;       // bumps on every render; stale async work checks it and bails
  let headings = [];
  let activeId = null;

  const ICONS = {
    doc: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5"/><path d="M9 13h6M9 17h4"/></svg>',
    pdf: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5"/><path d="M8.5 15.5h1.2a1.3 1.3 0 0 0 0-2.6H8.5v4.1M13 12.9v4.1h1a2 2 0 0 0 0-4.1z"/></svg>',
    logo: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 17V7l4 5 4-5v10"/><path d="M17 7v10M14 14l3 3 3-3"/></svg>',
  };

  const renderer = window.holotextMarkdown({
    markdownit: window.markdownit,
    taskLists: window.markdownitTaskLists,
    footnote: window.markdownitFootnote,
    emoji: window.markdownitEmoji,
    katex: window.markdownitKatex,
    hljs: window.hljs,
  });
  const escapeHtml = renderer.escapeHtml;

  // #toast is the page's one live region (role=status). A message is set in it even when nothing is shown,
  // so screen readers announce it; clearing first lets a repeated message be announced again.
  function announce(msg) {
    toastEl.textContent = "";
    requestAnimationFrame(() => { toastEl.textContent = msg; });
  }

  function toast(msg) {
    announce(msg);
    toastEl.classList.add("show");
    clearTimeout(toast._t);
    toast._t = setTimeout(() => toastEl.classList.remove("show"), 1600);
  }

  /* ───────────── Mermaid ───────────── */

  function cssVar(name) { return getComputedStyle(document.documentElement).getPropertyValue(name).trim(); }

  // "flowchart" → "Flowchart diagram", "sequenceDiagram" → "Sequence diagram"; anything else → "Diagram".
  function diagramLabel(src) {
    const m = /^\s*([A-Za-z]+)/.exec(src);
    const word = m ? m[1].replace(/Diagram$/i, "") : "";
    if (!word) return "Diagram";
    const words = word.replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase();
    return words[0].toUpperCase() + words.slice(1) + " diagram";
  }

  function markDiagram(body, src) {
    body.setAttribute("role", "img");
    body.setAttribute("aria-label", diagramLabel(src));
  }

  function configureMermaid() {
    const dark = theme === "dark";
    mermaid.initialize({
      startOnLoad: false,
      securityLevel: "strict",
      theme: "base",
      fontFamily: "Inter, IBM Plex Sans, sans-serif",
      flowchart: { curve: "basis", padding: 14, htmlLabels: true },
      sequence: { mirrorActors: false },
      gantt: { axisFormat: "%b %d", barHeight: 24, barGap: 6, fontSize: 12, sectionFontSize: 12, leftPadding: 90 },
      pie: { textPosition: 0.68 },
      themeVariables: {
        darkMode: dark,
        fontFamily: "Inter, IBM Plex Sans, sans-serif",
        fontSize: "14px",
        background: cssVar("--surface"),
        primaryColor: dark ? "#2a2550" : "#ece9ff",
        primaryTextColor: cssVar("--text-strong"),
        primaryBorderColor: cssVar("--accent"),
        secondaryColor: dark ? "#123341" : "#dff6fb",
        secondaryBorderColor: cssVar("--accent-2"),
        secondaryTextColor: cssVar("--text-strong"),
        tertiaryColor: dark ? "#1b2130" : "#f4f5fa",
        tertiaryBorderColor: cssVar("--border-strong"),
        tertiaryTextColor: cssVar("--text"),
        lineColor: dark ? "#7d86a0" : "#8a93a6",
        textColor: cssVar("--text"),
        mainBkg: dark ? "#2a2550" : "#ece9ff",
        nodeBorder: cssVar("--accent"),
        clusterBkg: dark ? "rgba(139,123,255,0.06)" : "rgba(109,93,252,0.05)",
        clusterBorder: cssVar("--border-strong"),
        edgeLabelBackground: cssVar("--surface"),
        noteBkgColor: dark ? "#3a3220" : "#fff7d6",
        noteTextColor: cssVar("--text-strong"),
        noteBorderColor: cssVar("--warning"),
        actorBkg: dark ? "#2a2550" : "#ece9ff",
        actorBorder: cssVar("--accent"),
        actorTextColor: cssVar("--text-strong"),
        signalColor: cssVar("--text"),
        signalTextColor: cssVar("--text"),
        labelBoxBkgColor: cssVar("--surface-2"),
        labelBoxBorderColor: cssVar("--border-strong"),
        labelTextColor: cssVar("--text"),
        loopTextColor: cssVar("--text"),
        activationBkgColor: cssVar("--surface-2"),
        pie1: "#8b7bff", pie2: "#22d3ee", pie3: "#34d399", pie4: "#fbbf24",
        pie5: "#f87171", pie6: "#f472b6", pie7: "#60a5fa", pie8: "#a3e635",
        pieStrokeColor: cssVar("--surface"), pieOuterStrokeColor: cssVar("--border-strong"),
        pieTitleTextColor: cssVar("--text-strong"), pieSectionTextColor: "#ffffff",
        pieLegendTextColor: cssVar("--text"),
        pieOpacity: "0.92",
        sectionBkgColor: dark ? "rgba(139,123,255,0.07)" : "rgba(109,93,252,0.05)",
        altSectionBkgColor: "transparent",
        sectionBkgColor2: dark ? "rgba(34,211,238,0.06)" : "rgba(8,145,178,0.05)",
        gridColor: cssVar("--border-strong"),
        taskBkgColor: dark ? "#3b3375" : "#d9d3ff",
        taskBorderColor: cssVar("--accent"),
        taskTextColor: cssVar("--text-strong"),
        taskTextLightColor: cssVar("--text-strong"),
        taskTextOutsideColor: cssVar("--text"),
        taskTextDarkColor: cssVar("--text-strong"),
        activeTaskBkgColor: dark ? "#0e4a5a" : "#c9f1f9",
        activeTaskBorderColor: cssVar("--accent-2"),
        doneTaskBkgColor: dark ? "#1d4a3a" : "#c8f0dc",
        doneTaskBorderColor: cssVar("--tip"),
        critBkgColor: dark ? "#5a1f2a" : "#fde0e0",
        critBorderColor: cssVar("--caution"),
        todayLineColor: cssVar("--accent-2"),
        titleColor: cssVar("--text-strong"),
        git0: "#8b7bff", git1: "#22d3ee", git2: "#34d399", git3: "#fbbf24",
        cScale0: "#8b7bff", cScale1: "#22d3ee", cScale2: "#34d399", cScale3: "#fbbf24",
      },
    });
  }

  let mermaidSeq = 0;
  // Mermaid measures label text while laying out; measuring with a fallback font clips labels later.
  const fontsReady = Promise.all([
    document.fonts.load('400 14px "Inter"'), document.fonts.load('600 14px "Inter"'),
    document.fonts.load('400 14px "JetBrains Mono"'),
  ]).catch(() => {}).then(() => document.fonts.ready);

  // Rendered diagrams by theme + source. Live reload re-renders the whole page on every save; re-running
  // mermaid.render for unchanged diagrams costs time and memory that the renderer process never gives back.
  const svgCache = new Map();
  const SVG_CACHE_LIMIT = 64;
  function cacheSvg(key, value) {
    svgCache.delete(key);
    svgCache.set(key, value);
    if (svgCache.size > SVG_CACHE_LIMIT) svgCache.delete(svgCache.keys().next().value);
  }

  async function renderMermaid(gen) {
    await fontsReady;
    if (gen !== generation) return;
    let configured = false;
    for (const body of docEl.querySelectorAll(".mermaid-body")) {
      if (gen !== generation) return;
      const src = body.dataset.src;
      const key = theme + "\n" + src;
      const hit = svgCache.get(key);
      if (hit) {
        cacheSvg(key, hit);
        body.innerHTML = hit.svg;
        hit.bindFunctions && hit.bindFunctions(body);
        markDiagram(body, src);
        body.classList.remove("loading");
        continue;
      }
      if (!configured) { configureMermaid(); configured = true; }
      try {
        const { svg, bindFunctions } = await mermaid.render(`mmd-${++mermaidSeq}`, src);
        if (gen !== generation) return;
        cacheSvg(key, { svg, bindFunctions });
        body.innerHTML = svg;
        bindFunctions && bindFunctions(body);
        markDiagram(body, src);
      } catch (err) {
        if (gen !== generation) return;
        body.innerHTML = `<div class="mermaid-error">⚠ ${escapeHtml(String(err && err.message || err))}</div>`;
        body.closest(".mermaid-card").classList.remove("zoomable");
        // mermaid leaves an error svg in <body> on failure
        document.querySelectorAll(`body > [id^="dmmd-"], body > svg[id^="mmd-"]`).forEach((n) => n.remove());
      }
      body.classList.remove("loading");
    }
    // mermaid can leave its temporary render containers in <body>.
    document.querySelectorAll(`body > [id^="dmmd-"]`).forEach((n) => n.remove());
  }

  /* ───────────── Lightbox (pan/zoom) ───────────── */

  const lb = { el: $("#lightbox"), stage: $("#lightbox .lb-stage"), canvas: $("#lightbox .lb-canvas"), s: 1, x: 0, y: 0 };
  function lbApply() { lb.canvas.style.transform = `translate(${lb.x}px, ${lb.y}px) scale(${lb.s})`; }
  function lbFit() {
    const svg = lb.canvas.querySelector("svg");
    if (!svg) return;
    const box = svg.getBoundingClientRect();
    const w = box.width / lb.s, h = box.height / lb.s;
    const sw = lb.stage.clientWidth, sh = lb.stage.clientHeight;
    lb.s = Math.min((sw - 80) / w, (sh - 80) / h, 3);
    lb.x = (sw - w * lb.s) / 2;
    lb.y = (sh - h * lb.s) / 2;
    lbApply();
  }
  // The button that opened the lightbox gets focus back when it closes.
  let lbOpener = null;
  function openLightbox(svgEl, opener) {
    lb.canvas.innerHTML = "";
    const clone = svgEl.cloneNode(true);
    const vb = svgEl.viewBox && svgEl.viewBox.baseVal;
    if (vb && vb.width) { clone.setAttribute("width", vb.width); clone.setAttribute("height", vb.height); }
    clone.style.maxWidth = "none";
    lb.canvas.appendChild(clone);
    lbOpener = opener || null;
    lb.el.hidden = false;
    lb.s = 1; lb.x = 0; lb.y = 0; lbApply();
    lb.el.querySelector(".lb-close").focus();
    requestAnimationFrame(lbFit);
  }
  function closeLightbox() {
    const wasOpen = !lb.el.hidden;
    lb.el.hidden = true; lb.canvas.innerHTML = "";
    if (wasOpen && lbOpener && lbOpener.isConnected) lbOpener.focus();
    lbOpener = null;
  }
  lb.stage.addEventListener("wheel", (e) => {
    e.preventDefault();
    const r = lb.stage.getBoundingClientRect();
    const mx = e.clientX - r.left, my = e.clientY - r.top;
    const k = Math.exp(-e.deltaY * 0.0015);
    const ns = Math.min(Math.max(lb.s * k, 0.1), 12);
    lb.x = mx - (mx - lb.x) * (ns / lb.s);
    lb.y = my - (my - lb.y) * (ns / lb.s);
    lb.s = ns; lbApply();
  }, { passive: false });
  let drag = null;
  lb.stage.addEventListener("pointerdown", (e) => { drag = { x: e.clientX - lb.x, y: e.clientY - lb.y }; lb.stage.setPointerCapture(e.pointerId); });
  lb.stage.addEventListener("pointermove", (e) => { if (drag) { lb.x = e.clientX - drag.x; lb.y = e.clientY - drag.y; lbApply(); } });
  lb.stage.addEventListener("pointerup", () => { drag = null; });
  lb.el.addEventListener("click", (e) => {
    const act = e.target.dataset && e.target.dataset.act;
    if (act === "close") closeLightbox();
    if (act === "reset") lbFit();
  });
  // While the lightbox is open, Tab stays inside it and Escape closes it.
  document.addEventListener("keydown", (e) => {
    if (lb.el.hidden) return;
    if (e.key === "Escape") return closeLightbox();
    if (e.key !== "Tab") return;
    const buttons = lb.el.querySelectorAll("button");
    const first = buttons[0], last = buttons[buttons.length - 1];
    const active = document.activeElement;
    const outside = !lb.el.contains(active);
    if (e.shiftKey && (active === first || outside)) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && (active === last || outside)) { e.preventDefault(); first.focus(); }
  });

  /* ───────────── Interaction ───────────── */

  function copyText(text, btn, label) {
    if (bridge) bridge.copyText(text);
    else navigator.clipboard && navigator.clipboard.writeText(text);
    if (btn) {
      const old = btn.textContent;
      btn.textContent = "Copied ✓"; btn.classList.add("ok");
      announce("Copied");
      setTimeout(() => { btn.textContent = old; btn.classList.remove("ok"); }, 1300);
    } else toast(label || "Copied");
  }

  document.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-act]");
    if (btn && !btn.closest("#lightbox")) {
      const act = btn.dataset.act;
      const card = btn.closest(".code-card, .mermaid-card");
      if (act === "copy") return copyText(card.querySelector("pre code").innerText, btn);
      if (act === "mm-copy") {
        const svg = card.querySelector(".mermaid-body svg");
        return svg ? copyText(svg.outerHTML, btn) : toast("Diagram not rendered");
      }
      if (act === "mm-source") return copyText(card.querySelector(".mermaid-body").dataset.src, btn);
      if (act === "mm-expand") {
        const svg = card.querySelector(".mermaid-body svg");
        return svg && openLightbox(svg, btn);
      }
      if (act === "open" && bridge) return bridge.requestOpen();
      if (act === "sample" && bridge) return bridge.openSample();
      return;
    }
    const recent = e.target.closest(".recent-item");
    if (recent && bridge) return bridge.openPath(recent.dataset.path);

    const body = e.target.closest(".mermaid-card.zoomable .mermaid-body");
    if (body && body.querySelector("svg")) {
      return openLightbox(body.querySelector("svg"), body.closest(".mermaid-card").querySelector('[data-act="mm-expand"]'));
    }

    const a = e.target.closest("a[href]");
    if (!a) return;
    const raw = a.getAttribute("href");
    if (raw.startsWith("#")) {
      e.preventDefault();
      if (bridge) bridge.anchorJump(decodeURIComponent(raw.slice(1)));
      else scrollToHeading(decodeURIComponent(raw.slice(1)));
      return;
    }
    e.preventDefault();
    if (bridge) bridge.openLink(a.href);
  });

  function scrollToHeading(id) {
    const el = document.getElementById(id);
    if (!el) return;
    el.scrollIntoView({ behavior: reduceMotion() ? "auto" : "smooth", block: "start" });
    el.classList.remove("flash"); void el.offsetWidth; el.classList.add("flash");
  }

  /* Reading position: the Qt side keeps back/forward history and needs to know where the reader is. */
  const topEl = $("#to-top");
  let viewTimer = 0;
  let topTimer = 0;
  const reduceMotion = () => matchMedia("(prefers-reduced-motion: reduce)").matches;
  const absTop = (el) => el.getBoundingClientRect().top + window.scrollY;

  function viewState() {
    const y = Math.round(window.scrollY);
    let anchor = "", offset = 0;
    if (!docEl.hidden) {
      for (const hd of headings) {
        const el = document.getElementById(hd.id);
        if (!el) continue;
        const top = absTop(el);
        if (top <= window.scrollY + 80) { anchor = hd.id; offset = Math.round(window.scrollY - top); }
      }
    }
    return { anchor, offset, y };
  }

  function reportView() {
    if (bridge && !docEl.hidden) bridge.viewStateChanged(JSON.stringify(viewState()));
  }

  function restoreView(state) {
    const el = state && state.anchor && document.getElementById(state.anchor);
    if (el) window.scrollTo({ top: absTop(el) + (state.offset || 0), behavior: "instant" });
    else window.scrollTo({ top: (state && state.y) || 0, behavior: "instant" });
    onScroll();
    reportView();
  }

  /* Back to top: only on long pages, after scrolling, and it moves focus to the start without a history entry. */
  function shouldShowTop(scrollY, clientH, scrollH, docHidden) {
    return !docHidden && scrollH > 4 * clientH && scrollY > 1.5 * clientH;
  }

  function updateTop() {
    const h = document.documentElement;
    const want = shouldShowTop(window.scrollY, h.clientHeight, h.scrollHeight, docEl.hidden);
    clearTimeout(topTimer);
    if (want) {
      if (topEl.hidden) { topEl.hidden = false; void topEl.offsetWidth; }
      topEl.classList.add("show");
    } else if (!topEl.hidden) {
      topEl.classList.remove("show");
      if (reduceMotion()) topEl.hidden = true;
      else topTimer = setTimeout(() => { topEl.hidden = true; }, 160);
    }
  }

  function scrollToTop() {
    window.scrollTo({ top: 0, behavior: reduceMotion() ? "instant" : "smooth" });
    docEl.setAttribute("tabindex", "-1");
    docEl.focus({ preventScroll: true });
  }
  topEl.addEventListener("click", scrollToTop);

  function onScroll() {
    const h = document.documentElement;
    const max = h.scrollHeight - h.clientHeight;
    progressEl.style.width = docEl.hidden || max <= 0 ? "0" : `${(h.scrollTop / max) * 100}%`;
    updateTop();
    if (!docEl.hidden) { clearTimeout(viewTimer); viewTimer = setTimeout(reportView, 150); }
    if (docEl.hidden || !headings.length) return;
    let current = headings[0].id;
    for (const hd of headings) {
      const el = document.getElementById(hd.id);
      if (el && el.getBoundingClientRect().top < 140) current = hd.id; else break;
    }
    if (h.scrollTop + h.clientHeight >= h.scrollHeight - 4) current = headings[headings.length - 1].id;
    if (current !== activeId) {
      activeId = current;
      bridge && bridge.activeHeading(current);
    }
  }
  let scrollRaf = 0;
  window.addEventListener("scroll", () => { if (!scrollRaf) scrollRaf = requestAnimationFrame(() => { scrollRaf = 0; onScroll(); }); }, { passive: true });

  /* Drag & drop: let Qt open the dropped file. */
  ["dragenter", "dragover"].forEach((t) => document.addEventListener(t, (e) => {
    e.preventDefault();
    const dz = $(".dropzone"); dz && dz.classList.add("over");
  }));
  document.addEventListener("dragleave", (e) => { if (!e.relatedTarget) { const dz = $(".dropzone"); dz && dz.classList.remove("over"); } });
  document.addEventListener("drop", (e) => {
    e.preventDefault();
    const dz = $(".dropzone"); dz && dz.classList.remove("over");
    const uri = e.dataTransfer.getData("text/uri-list").split(/\r?\n/).find((l) => l && !l.startsWith("#"));
    if (uri && bridge) bridge.openLink(uri);
  });

  /* ───────────── Public API (called from Qt) ───────────── */

  function setBase(href) {
    let base = document.querySelector("base");
    if (!base) { base = document.createElement("base"); document.head.prepend(base); }
    base.href = href;
  }

  // Each render replaces the whole document, and live reload renders on every save. Blink frees the old DOM
  // only on a full collection, which it postpones while memory is plentiful: a file saved a few hundred times
  // grew the renderer by gigabytes. The app enables gc() (--js-flags=--expose-gc) so the page can collect
  // once things are quiet; a burst of saves costs one collection.
  let collectTimer = 0;
  function scheduleCollect() {
    if (typeof window.gc !== "function") return;
    clearTimeout(collectTimer);
    collectTimer = setTimeout(() => window.gc(), 1000);
  }

  const api = {
    render(source, baseHref, keepScroll, restore) {
      const gen = ++generation;
      const y = keepScroll ? window.scrollY : 0;
      setBase(baseHref);
      const { html, headings: heads, stats } = renderer.render(source);
      welcomeEl.hidden = true;
      closeLightbox();
      docEl.hidden = false;
      if (!keepScroll) { docEl.style.animation = "none"; void docEl.offsetWidth; docEl.style.animation = ""; }
      docEl.innerHTML = html;
      headings = heads;
      activeId = null;
      if (restore && !keepScroll) restoreView(restore);
      else window.scrollTo({ top: y, behavior: "instant" });
      if (bridge) {
        bridge.outlineReady(JSON.stringify(headings));
        bridge.statsReady(JSON.stringify(stats));
      }
      renderMermaid(gen).then(() => {
        if (gen !== generation) return;
        if (keepScroll) window.scrollTo({ top: y, behavior: "instant" });
        else if (restore) restoreView(restore);
        onScroll();
        reportView();
        scheduleCollect();
      });
      onScroll();
    },

    showWelcome(recents, mac) {
      const mod = mac ? "⌘" : "Ctrl";
      generation++;
      docEl.hidden = true; docEl.innerHTML = ""; headings = [];
      const items = (recents || []).map((p) => {
        const name = p.split("/").pop();
        const dir = p.slice(0, p.length - name.length - 1).replace(/^\/(home|Users)\/[^/]+/, "~");
        const icon = /\.pdf$/i.test(p) ? ICONS.pdf : ICONS.doc;
        return `<li><button type="button" class="recent-item" data-path="${escapeHtml(p)}" aria-label="${escapeHtml(name + ", " + dir)}">
          <span class="ri-icon" aria-hidden="true">${icon}</span>
          <span class="ri-text"><span class="ri-name">${escapeHtml(name)}</span><span class="ri-path">${escapeHtml(dir)}</span></span></button></li>`;
      }).join("");
      welcomeEl.innerHTML = `
        <div class="hero-logo" aria-hidden="true">${ICONS.logo}</div>
        <h1 class="hero-title" id="welcome-title">Markdown, beautifully.</h1>
        <p class="hero-sub">Open a document to read it with live reload, syntax highlighting, math and Mermaid diagrams — or open a PDF.</p>
        <div class="hero-actions">
          <button class="btn primary" data-act="open">Open a file…</button>
          <button class="btn" data-act="sample">View the showcase</button>
        </div>
        <div class="dropzone">Drop a <b>.md</b> or <b>.pdf</b> file anywhere in this window</div>
        ${items ? `<div class="recent"><h3>Recent</h3><ul class="recent-list">${items}</ul></div>` : ""}
        <div class="shortcuts">
          <span><kbd>${mod}</kbd> <kbd>O</kbd> Open</span>
          <span><kbd>${mod}</kbd> <kbd>F</kbd> Find</span>
          <span><kbd>${mod}</kbd> <kbd>T</kbd> Theme</span>
          <span><kbd>${mod}</kbd> <kbd>B</kbd> Sidebar</span>
          <span><kbd>${mod}</kbd> <kbd>+</kbd>/<kbd>-</kbd> Zoom</span>
        </div>`;
      welcomeEl.hidden = false;
      onScroll();
      updateTop();
    },

    setTheme(name, rerender) {
      theme = name === "light" ? "light" : "dark";
      document.documentElement.dataset.theme = theme;
      if (!rerender || docEl.hidden) return;
      // Re-render diagrams with the new palette.
      const gen = ++generation;
      for (const body of docEl.querySelectorAll(".mermaid-body")) { body.innerHTML = ""; body.classList.add("loading"); }
      renderMermaid(gen);
    },

    scrollToHeading,
    viewState,
    restoreView,
    scrollToTop,
    toast,

    // Forces a fresh compositor frame. Some Wayland compositors drop the web view's last frame when
    // the window is hidden or covered; with static content Chromium wouldn't draw again on its own.
    repaint() {
      repaintEl.style.opacity = repaintEl.style.opacity === "0.01" ? "0.02" : "0.01";
    },
  };
  const repaintEl = document.createElement("div");
  repaintEl.setAttribute("aria-hidden", "true");
  repaintEl.style.cssText = "position:fixed;left:0;top:0;width:1px;height:1px;pointer-events:none;opacity:0.01";
  document.body.appendChild(repaintEl);
  window.holotext = api;

  new QWebChannel(qt.webChannelTransport, (channel) => {
    bridge = channel.objects.bridge;
    bridge.pageReady();
  });
})();
