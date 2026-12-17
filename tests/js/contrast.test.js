// WCAG AA contrast of the window chrome's colors (qml/Theme.qml), in both themes.
// The page's own colors are checked by axe-core (npm run test:a11y), which measures what is actually drawn.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

const theme = fs.readFileSync(path.join(__dirname, "..", "..", "qml", "Theme.qml"), "utf8");

// The dark and light values of a `name: ... dark ? "#dark" : "#light"` token (the last such pair on its line,
// so `increaseContrast ? … : dark ? "#a" : "#b"` gives the normal values).
function token(name) {
  const line = theme.split("\n").find((l) => new RegExp(`property color ${name}:`).test(l));
  assert.ok(line, `Theme.qml has no color ${name}`);
  const pairs = [...line.matchAll(/dark \? "(#[0-9a-fA-F]{6})" : "(#[0-9a-fA-F]{6})"/g)];
  assert.ok(pairs.length, `${name} has no dark/light pair`);
  const [, dark, light] = pairs[pairs.length - 1];
  return { dark, light };
}

function luminance(hex) {
  const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255)
    .map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}

function ratio(a, b) {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
}

const backgrounds = ["bg", "sidebar", "surface", "surface2"];
const rules = [
  // [foreground token, minimum ratio, what it is]
  ["text", 4.5, "body text"],
  ["textStrong", 4.5, "titles"],
  ["muted", 4.5, "secondary text"],
  ["focusRing", 3, "keyboard focus ring (UI component, WCAG 1.4.11)"],
];

for (const mode of ["dark", "light"]) {
  for (const [fg, min, what] of rules) {
    for (const bgName of backgrounds) {
      test(`${mode}: ${fg} (${what}) on ${bgName} ≥ ${min}:1`, () => {
        const r = ratio(token(fg)[mode], token(bgName)[mode]);
        assert.ok(r >= min, `${fg} ${token(fg)[mode]} on ${bgName} ${token(bgName)[mode]} is ${r.toFixed(2)}:1`);
      });
    }
  }
}

test("Increase Contrast borders are ≥ 3:1 on every background", () => {
  const line = theme.split("\n").find((l) => /property color border:/.test(l));
  const m = line.match(/increaseContrast \? \(dark \? "(#[0-9a-fA-F]{6})" : "(#[0-9a-fA-F]{6})"\)/);
  assert.ok(m, "border has no increaseContrast values");
  for (const [mode, value] of [["dark", m[1]], ["light", m[2]]]) {
    for (const bgName of backgrounds) {
      const r = ratio(value, token(bgName)[mode]);
      assert.ok(r >= 3, `${mode} border ${value} on ${bgName} is ${r.toFixed(2)}:1`);
    }
  }
});
