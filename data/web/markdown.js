/* holotext — Markdown → HTML pipeline. DOM-free so it runs in the page and under `node --test`.
 *
 * Browser: window.holotextMarkdown(libs)   Node: require("./markdown.js")(libs)
 * libs = { markdownit, taskLists, footnote, emoji, katex, hljs }  (katex = the markdown-it plugin)
 */
(function (root, factory) {
  if (typeof module === "object" && module.exports) module.exports = factory;
  else root.holotextMarkdown = factory;
})(typeof self !== "undefined" ? self : this, function createRenderer(libs) {
  "use strict";

  const ICONS = {
    diagram: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="6" rx="1.5"/><rect x="14" y="15" width="7" height="6" rx="1.5"/><path d="M6.5 9v3.5a2 2 0 0 0 2 2H14M17.5 15v-2"/></svg>',
    note: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/></svg>',
    tip: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3z"/></svg>',
    important: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/><path d="M12 7v4M12 14h.01"/></svg>',
    warning: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/></svg>',
    caution: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7.9 2h8.2L22 7.9v8.2L16.1 22H7.9L2 16.1V7.9z"/><path d="M12 8v4M12 16h.01"/></svg>',
  };
  const CALLOUT_RE = /^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*/i;

  const escapeHtml = (s) => s.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

  function slugify(text, used) {
    const base = text.toLowerCase().trim()
      .replace(/<[^>]+>/g, "")
      .replace(/[^\p{L}\p{N}\s-]/gu, "")
      .replace(/\s+/g, "-") || "section";
    let slug = base, n = 1;
    while (used.has(slug)) slug = `${base}-${n++}`;
    used.add(slug);
    return slug;
  }

  function stripFrontMatter(src) {
    const m = /^---\r?\n[\s\S]*?\r?\n(---|\.\.\.)\r?\n/.exec(src);
    return m ? src.slice(m[0].length) : src;
  }

  function countWords(text) {
    const m = text.replace(/```[\s\S]*?```/g, " ").match(/[\p{L}\p{N}][\p{L}\p{N}'’-]*/gu);
    return m ? m.length : 0;
  }

  const { hljs } = libs;
  const md = libs.markdownit({
    html: true,
    linkify: true,
    typographer: true,
    highlight(code, lang) {
      if (hljs && lang && hljs.getLanguage(lang)) {
        try { return hljs.highlight(code, { language: lang, ignoreIllegals: true }).value; } catch (_) {}
      }
      return escapeHtml(code);
    },
  })
    .use(libs.taskLists, { enabled: false, label: true })
    .use(libs.footnote)
    .use(libs.emoji.full || libs.emoji)
    .use(libs.katex, { throwOnError: false });

  // ==mark==
  md.inline.ruler.before("emphasis", "mark", (state, silent) => {
    const src = state.src, start = state.pos;
    if (src.charCodeAt(start) !== 0x3d || src.charCodeAt(start + 1) !== 0x3d) return false;
    const end = src.indexOf("==", start + 2);
    if (end < 0 || end === start + 2) return false;
    if (!silent) {
      state.push("mark_open", "mark", 1);
      const t = state.push("text", "", 0);
      t.content = src.slice(start + 2, end);
      state.push("mark_close", "mark", -1);
    }
    state.pos = end + 2;
    return true;
  });

  // Headings get stable, de-duplicated ids and are collected for the outline.
  md.core.ruler.push("heading_ids", (state) => {
    const used = new Set();
    const toks = state.tokens;
    for (let i = 0; i < toks.length; i++) {
      if (toks[i].type !== "heading_open") continue;
      const text = toks[i + 1].children
        .filter((t) => t.type === "text" || t.type === "code_inline" || t.type === "emoji")
        .map((t) => t.content || t.markup).join("");
      const id = slugify(text, used);
      toks[i].attrSet("id", id);
      state.env.headings.push({ level: Number(toks[i].tag.slice(1)), text, id });
    }
  });
  const defaultHeadingOpen = md.renderer.rules.heading_open || ((t, i, o, e, s) => s.renderToken(t, i, o));
  md.renderer.rules.heading_open = (tokens, idx, opts, env, self) =>
    defaultHeadingOpen(tokens, idx, opts, env, self) + `<a class="anchor" href="#${tokens[idx].attrGet("id")}" tabindex="-1" aria-hidden="true">#</a>`;

  // GitHub alerts: > [!NOTE] … becomes a titled callout blockquote.
  md.core.ruler.push("callouts", (state) => {
    const toks = state.tokens;
    for (let i = 0; i < toks.length; i++) {
      if (toks[i].type !== "blockquote_open") continue;
      const para = toks[i + 1], inline = toks[i + 2];
      if (!para || para.type !== "paragraph_open" || !inline || inline.type !== "inline") continue;
      const first = inline.children[0];
      const m = first && first.type === "text" ? CALLOUT_RE.exec(first.content) : null;
      if (!m) continue;
      const kind = m[1].toLowerCase();
      first.content = first.content.slice(m[0].length);
      const kids = inline.children;
      while (kids.length && ((kids[0].type === "text" && !kids[0].content) || kids[0].type === "softbreak" || kids[0].type === "hardbreak")) kids.shift();
      toks[i].attrJoin("class", `callout ${kind}`);
      const title = new state.Token("html_block", "", 0);
      title.content = `<div class="callout-title">${ICONS[kind]}${kind[0].toUpperCase()}${kind.slice(1)}</div>\n`;
      if (kids.length) toks.splice(i + 1, 0, title);
      else toks.splice(i + 1, 3, title); // marker was the whole paragraph
    }
  });

  // Code fences become cards; ```mermaid becomes a diagram card rendered later in the page.
  md.renderer.rules.fence = (tokens, idx, opts, env) => {
    const tok = tokens[idx];
    const lang = (tok.info || "").trim().split(/\s+/)[0].toLowerCase();
    if (lang === "mermaid") {
      if (env) env.diagrams = (env.diagrams || 0) + 1;
      return `<div class="mermaid-card zoomable">
        <div class="code-head"><span class="mermaid-badge">${ICONS.diagram}<span class="code-lang">Mermaid</span></span>
        <span class="spacer"></span>
        <button class="chip-btn" data-act="mm-source" aria-label="Copy diagram source">Source</button>
        <button class="chip-btn" data-act="mm-copy" aria-label="Copy SVG diagram">Copy SVG</button>
        <button class="chip-btn" data-act="mm-expand" aria-label="Expand diagram">Expand</button></div>
        <div class="mermaid-body loading" data-src="${escapeHtml(tok.content)}"></div></div>`;
    }
    const body = opts.highlight(tok.content, lang) || escapeHtml(tok.content);
    const label = lang ? escapeHtml(lang) : "text";
    return `<div class="code-card"><div class="code-head"><span class="code-dots"><i></i><i></i><i></i></span>
      <span class="code-lang">${label}</span><span class="spacer"></span>
      <button class="chip-btn" data-act="copy" aria-label="Copy code">Copy</button></div>
      <pre><code class="hljs language-${label}">${body}</code></pre></div>`;
  };

  // Tables scroll inside a rounded wrapper.
  md.renderer.rules.table_open = () => '<div class="table-wrap"><table>';
  md.renderer.rules.table_close = () => "</table></div>";

  // Task-list boxes are read-only; each gets the text of its item as its accessible name.
  function labelTaskBoxes(html) {
    return html.replace(/<input class="task-list-item-checkbox"([^>]*)>([\s\S]*?)<\/label>/g, (_, attrs, inner) => {
      const text = inner.replace(/<[^>]+>/g, "").replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
        .replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/\s+/g, " ").trim();
      return `<input class="task-list-item-checkbox"${attrs} aria-label="${escapeHtml(text)}">${inner}</label>`;
    });
  }

  function render(source) {
    const text = stripFrontMatter(source);
    const env = { headings: [], diagrams: 0 };
    const html = labelTaskBoxes(md.render(text, env));
    const words = countWords(text);
    return {
      html,
      headings: env.headings,
      stats: { words, minutes: Math.max(1, Math.round(words / 230)), diagrams: env.diagrams, headings: env.headings.length },
    };
  }

  return { render, slugify, stripFrontMatter, countWords, escapeHtml, md };
});
