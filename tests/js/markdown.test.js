// Unit tests for data/web/markdown.js, run with `node --test tests/js`.
// Loads the same vendored libraries the app ships, so no npm install is needed.
"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");

const WEB = path.join(__dirname, "..", "..", "data", "web");
const vendor = (f) => require(path.join(WEB, "vendor", f));

globalThis.window = globalThis;
globalThis.katex = vendor("katex/katex.min.js");
require(path.join(WEB, "vendor", "markdown-it-katex.js")); // sets window.markdownitKatex

const createRenderer = require(path.join(WEB, "markdown.js"));
const r = createRenderer({
  markdownit: vendor("markdown-it.min.js"),
  taskLists: vendor("markdown-it-task-lists.min.js"),
  footnote: vendor("markdown-it-footnote.min.js"),
  emoji: vendor("markdown-it-emoji.min.js"),
  katex: globalThis.markdownitKatex,
  hljs: vendor("highlight.min.js"),
});

test("slugify lowercases, strips punctuation and de-duplicates", () => {
  const used = new Set();
  assert.equal(r.slugify("Hello, World!", used), "hello-world");
  assert.equal(r.slugify("Hello World", used), "hello-world-1");
  assert.equal(r.slugify("Hello World", used), "hello-world-2");
  assert.equal(r.slugify("Ñandú & café", new Set()), "ñandú-café");
  assert.equal(r.slugify("???", new Set()), "section");
});

test("front matter is stripped only at the very start", () => {
  assert.equal(r.stripFrontMatter("---\ntitle: x\n---\n# Hi\n"), "# Hi\n");
  assert.equal(r.stripFrontMatter("---\ntitle: x\n...\nbody"), "body");
  assert.equal(r.stripFrontMatter("# Hi\n---\na: b\n---\n"), "# Hi\n---\na: b\n---\n");
});

test("countWords ignores fenced code", () => {
  assert.equal(r.countWords("one two three"), 3);
  assert.equal(r.countWords("one\n```js\nconst a = b + c;\n```\ntwo"), 2);
  assert.equal(r.countWords("it's well-known"), 2);
  assert.equal(r.countWords(""), 0);
});

test("headings get ids, anchors and are collected for the outline", () => {
  const { html, headings } = r.render("# Title\n\n## Intro\n\n## Intro\n\n### `code` part\n");
  assert.deepEqual(headings, [
    { level: 1, text: "Title", id: "title" },
    { level: 2, text: "Intro", id: "intro" },
    { level: 2, text: "Intro", id: "intro-1" },
    { level: 3, text: "code part", id: "code-part" },
  ]);
  assert.match(html, /<h2 id="intro-1"><a class="anchor" href="#intro-1"/);
});

test("mermaid fences become diagram cards with escaped source and are counted", () => {
  const src = "```mermaid\nflowchart LR\n  A[\"<b>x</b>\"] --> B\n```\n\n```mermaid\npie\n  \"a\" : 1\n```\n";
  const { html, stats } = r.render(src);
  assert.equal(stats.diagrams, 2);
  assert.equal((html.match(/class="mermaid-card zoomable"/g) || []).length, 2);
  assert.match(html, /data-src="flowchart LR\n  A\[&quot;&lt;b&gt;x&lt;\/b&gt;&quot;\] --&gt; B\n"/);
  assert.doesNotMatch(html, /<b>x<\/b>/);
});

test("code fences are highlighted cards with a language label", () => {
  const { html } = r.render("```python\ndef f():\n    return 1\n```\n");
  assert.match(html, /class="code-card"/);
  assert.match(html, /<span class="code-lang">python<\/span>/);
  assert.match(html, /<span class="hljs-keyword">def<\/span>/);
});

test("unknown or missing languages are escaped, not highlighted", () => {
  const { html } = r.render("```\n<script>alert(1)</script>\n```\n");
  assert.match(html, /<span class="code-lang">text<\/span>/);
  assert.match(html, /&lt;script&gt;alert\(1\)&lt;\/script&gt;/);
});

test("GitHub callouts get a class and a title, other blockquotes are untouched", () => {
  const { html } = r.render("> [!WARNING]\n> Be careful.\n\n> plain quote\n");
  assert.match(html, /<blockquote class="callout warning">\n<div class="callout-title"><svg[^]*?<\/svg>Warning<\/div>\n<p>Be careful.<\/p>/);
  assert.match(html, /<blockquote>\n<p>plain quote<\/p>/);
});

test("a callout marker alone in its paragraph leaves no empty paragraph", () => {
  const { html } = r.render("> [!note]\n>\n> Body text.\n");
  assert.match(html, /class="callout note"/);
  assert.doesNotMatch(html, /<p><\/p>/);
  assert.match(html, /<p>Body text.<\/p>/);
});

test("tables, task lists, footnotes, emoji, marks and math render", () => {
  const { html } = r.render([
    "| a | b |", "|---|---|", "| 1 | 2 |", "",
    "- [x] done", "- [ ] todo", "",
    "Note[^1] :rocket: ==hi== $x^2$", "", "[^1]: foot", "",
  ].join("\n"));
  assert.match(html, /<div class="table-wrap"><table>/);
  assert.match(html, /class="task-list-item-checkbox"[^>]*checked/);
  assert.match(html, /class="footnotes"/);
  assert.match(html, /🚀/);
  assert.match(html, /<mark>hi<\/mark>/);
  assert.match(html, /class="katex"/);
});

test("stats include words, reading time and heading count", () => {
  const words = Array.from({ length: 690 }, () => "word").join(" ");
  const { stats } = r.render(`# H\n\n${words}\n`);
  assert.deepEqual(stats, { words: 691, minutes: 3, diagrams: 0, headings: 1 });
});

test("the showcase document renders every feature without throwing", () => {
  const fs = require("node:fs");
  const src = fs.readFileSync(path.join(__dirname, "..", "..", "data", "samples", "showcase.md"), "utf8");
  const { html, headings, stats } = r.render(src);
  assert.equal(headings[0].text, "Welcome to Holotext");
  assert.equal(stats.diagrams, 7);
  assert.ok(html.length > 5000);
});
