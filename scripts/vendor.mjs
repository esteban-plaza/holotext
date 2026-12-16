#!/usr/bin/env node
// Copies the browser builds of the pinned npm packages into data/web/vendor.
// The app works offline, so these files are committed; Renovate bumps package.json and runs this.
import { cpSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const nm = join(root, "node_modules");
const out = join(root, "data", "web", "vendor");

const copies = [
  ["markdown-it/dist/markdown-it.min.js", "markdown-it.min.js"],
  ["markdown-it-task-lists/dist/markdown-it-task-lists.min.js", "markdown-it-task-lists.min.js"],
  ["markdown-it-footnote/dist/markdown-it-footnote.min.js", "markdown-it-footnote.min.js"],
  ["markdown-it-emoji/dist/markdown-it-emoji.min.js", "markdown-it-emoji.min.js"],
  ["@highlightjs/cdn-assets/highlight.min.js", "highlight.min.js"],
  ["mermaid/dist/mermaid.min.js", "mermaid.min.js"],
  ["katex/dist/katex.min.js", "katex/katex.min.js"],
  ["katex/dist/katex.min.css", "katex/katex.min.css"],
];

mkdirSync(join(out, "katex"), { recursive: true });
for (const [from, to] of copies) cpSync(join(nm, from), join(out, to));
rmSync(join(out, "katex", "fonts"), { recursive: true, force: true });
cpSync(join(nm, "katex/dist/fonts"), join(out, "katex", "fonts"), { recursive: true });

// @vscode/markdown-it-katex ships CommonJS only: wrap it so it registers window.markdownitKatex.
const katexPlugin = readFileSync(join(nm, "@vscode/markdown-it-katex/dist/index.js"), "utf8");
writeFileSync(
  join(out, "markdown-it-katex.js"),
  "/* @vscode/markdown-it-katex (MIT), wrapped for the browser */\n" +
    "(function(){var exports={};var require=function(){return window.katex;};\n" +
    katexPlugin +
    "\nwindow.markdownitKatex=exports.default;})();\n",
);
console.log(`vendored ${copies.length + 2} libraries into ${out}`);
