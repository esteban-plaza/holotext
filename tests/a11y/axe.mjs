// Accessibility audit of the rendered page: axe-core (WCAG 2.0/2.1/2.2 AA rules) in headless Chromium.
// Run with `npm run test:a11y`. The page is data/web/index.html loaded from file://, outside Qt, so the
// QWebChannel bootstrap at the end of app.js throws; that error is expected and ignored.
import { chromium } from "playwright";
import AxeBuilder from "@axe-core/playwright";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const indexUrl = pathToFileURL(path.join(root, "data/web/index.html")).href;
const samplesDir = pathToFileURL(path.join(root, "data/samples")).href + "/";
const showcase = await readFile(path.join(root, "data/samples/showcase.md"), "utf8");
const WCAG_TAGS = ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"];
const THEMES = ["dark", "light"];
const EXPECTED_ERROR = /qt|QWebChannel/i;

const failures = [];
let scans = 0;

const browser = await chromium.launch();
const context = await browser.newContext({ viewport: { width: 1100, height: 800 } });

async function openPage(scenario, theme) {
  const page = await context.newPage();
  const tag = `${scenario}/${theme}`;
  page.on("pageerror", (err) => {
    if (!EXPECTED_ERROR.test(err.message)) failures.push(`[${tag}] unexpected page error: ${err.message}`);
  });
  await page.goto(indexUrl);
  await page.waitForFunction(() => window.holotext !== undefined);
  await page.evaluate((t) => window.holotext.setTheme(t, false), theme);
  return page;
}

async function scan(page, scenario, theme) {
  scans++;
  const tag = `${scenario}/${theme}`;
  // Colors are measured mid-fade otherwise (document "rise", lightbox "fade", theme transitions).
  // Wait for finite animations and transitions to end; infinite ones (the welcome logo) are skipped.
  await page.evaluate(() => Promise.all(document.getAnimations()
    .filter((a) => Number.isFinite(a.effect.getComputedTiming().endTime))
    .map((a) => a.finished.catch(() => {}))));
  const results = await new AxeBuilder({ page }).withTags(WCAG_TAGS).analyze();
  for (const v of results.violations) {
    failures.push(`[${tag}] ${v.id} (${v.impact}): ${v.help} — ${v.nodes.length} nodes`);
    for (const node of v.nodes.slice(0, 3)) {
      const summary = (node.failureSummary || "").split("\n").map((s) => s.trim()).filter(Boolean).join(" ");
      failures.push(`    ${node.target.join(" ")}${summary ? `\n      ${summary}` : ""}`);
    }
  }
}

try {
  for (const theme of THEMES) {
    // 1. welcome
    {
      const page = await openPage("welcome", theme);
      await page.evaluate(() => window.holotext.showWelcome(
        ["/Users/me/notes/a.md", "/Users/me/papers/b.pdf"], false));
      await scan(page, "welcome", theme);
      await page.close();
    }

    // 2. showcase
    let showcasePage;
    {
      showcasePage = await openPage("showcase", theme);
      await showcasePage.evaluate(([text, base]) => window.holotext.render(text, base, false, null),
        [showcase, samplesDir]);
      await showcasePage.waitForFunction(() => !document.querySelector(".mermaid-body.loading"), null, { timeout: 20000 });
      await scan(showcasePage, "showcase", theme);
    }

    // 3. lightbox, opened from the first diagram's Expand button
    {
      await showcasePage.locator('.mermaid-card [data-act="mm-expand"]').first().click();
      await showcasePage.waitForSelector("#lightbox:not([hidden])", { state: "visible" });
      await scan(showcasePage, "lightbox", theme);
    }
    await showcasePage.close();
  }
} finally {
  await browser.close();
}

if (failures.length) {
  console.log(failures.join("\n"));
  const violations = failures.filter((f) => f.startsWith("["));
  console.log(`\na11y: ${violations.length} problems in ${scans} scans`);
  process.exitCode = 1;
} else {
  console.log(`a11y: 0 violations in ${scans} scans`);
}
