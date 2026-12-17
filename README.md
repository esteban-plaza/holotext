# Holotext

A Markdown and PDF viewer for Linux, macOS and Windows, built with Qt 6 and QML. It renders GitHub-flavored
Markdown with **Mermaid diagrams**, syntax-highlighted code and math, opens PDFs, and reloads live while you
edit the file in any editor. It only views documents; it doesn't edit them.

The name comes from Star Wars holocrons: little cubes that hold knowledge and light up when you open them.

![Holotext showing a document with a Mermaid flowchart (dark theme)](docs/screenshot-dark.png)

| Light theme with the outline | Start page |
|---|---|
| ![Light theme with the outline sidebar](docs/screenshot-light.png) | ![Start page with recent files](docs/screenshot-welcome.png) |

## Features

- **Mermaid diagrams**: flowcharts, sequence, class, state, Gantt, pie and mind maps, colored to match the theme. Click a diagram to open it full screen with pan and zoom, or copy its SVG or source.
- **GitHub-flavored Markdown**: tables, task lists, footnotes, emoji shortcodes, `==highlights==`, `> [!NOTE]` / `[!TIP]` / `[!WARNING]` callouts. YAML front matter is hidden.
- **Code blocks** with syntax highlighting and a copy button.
- **Math** with KaTeX: `$inline$` and `$$display$$`.
- **Live reload**: saving the file updates the view and keeps your scroll position.
- **PDFs**: opens `.pdf` files too (read only), with their outline, search, zoom and live reload.
- **Back and forward** like a browser (<kbd>Alt</kbd>+<kbd>←</kbd> / <kbd>→</kbd>, <kbd>⌘</kbd>+<kbd>[</kbd> / <kbd>]</kbd> on macOS, or the mouse's side buttons), back to where you were in each document. Long pages get a **back to top** button.
- **Navigation**: an optional outline sidebar (<kbd>Ctrl</kbd>+<kbd>B</kbd>) that follows your scroll position, the other Markdown files in the same folder, and links to other `.md` files that open inside the viewer.
- **Dark and light themes**, find in page, zoom, PDF export, drag and drop, recent files.
- **Native look on macOS**: translucent window chrome over the system material (Liquid Glass on macOS 26).
- **Fluent on Windows**: WinUI 3 style chrome (Segoe UI Variable, Fluent icons, system accent color) over Mica on Windows 11.
- **Works offline**: every library and font is bundled.

## Install

Download the files from the [latest release](https://github.com/esteban-plaza/holotext/releases/latest).

### Linux (Flatpak)

```sh
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user ./holotext-*-linux-x86_64.flatpak
flatpak run io.github.esteban_plaza.holotext README.md
```

The KDE 6.10 runtime and the QtWebEngine base app come from Flathub. Holotext shows up in your
application launcher; to make it the default app for Markdown files:

```sh
xdg-mime default io.github.esteban_plaza.holotext.desktop text/markdown
```

### Windows (x64)

Run `holotext-*-windows-x64-setup.exe`. It installs per user by default (no admin rights needed), adds a
Start menu entry and registers Holotext under **Open with** for `.md` files. SmartScreen may warn because the
installer isn't signed yet: **More info → Run anyway**.

### macOS (Apple Silicon)

Open the `.dmg` and drag **Holotext** to Applications. Unless the release is notarized, the first launch
is blocked: right-click the app and choose **Open**, or run
`xattr -dr com.apple.quarantine /Applications/Holotext.app`.

## Keyboard shortcuts

On macOS, <kbd>Ctrl</kbd> is <kbd>⌘</kbd>.

| Keys | Action |
|---|---|
| <kbd>Ctrl</kbd>+<kbd>O</kbd> | Open a file |
| <kbd>Ctrl</kbd>+<kbd>F</kbd> or <kbd>/</kbd> | Find in the document (<kbd>F3</kbd> / <kbd>Shift</kbd>+<kbd>F3</kbd> for next / previous) |
| <kbd>Ctrl</kbd>+<kbd>R</kbd> or <kbd>F5</kbd> | Reload |
| <kbd>Ctrl</kbd>+<kbd>B</kbd> | Show or hide the sidebar |
| <kbd>Ctrl</kbd>+<kbd>T</kbd> | Switch between dark and light |
| <kbd>Ctrl</kbd>+<kbd>+</kbd> / <kbd>-</kbd> / <kbd>0</kbd> | Zoom in / out / reset |
| <kbd>Ctrl</kbd>+<kbd>P</kbd> | Export to PDF |
| <kbd>Ctrl</kbd>+<kbd>W</kbd> | Close the document (back to the start page) |
| <kbd>Alt</kbd>+<kbd>←</kbd> / <kbd>→</kbd> (<kbd>⌘</kbd>+<kbd>[</kbd> / <kbd>]</kbd> on macOS) | Back / forward |
| <kbd>Ctrl</kbd>+<kbd>Home</kbd> (<kbd>⌘</kbd>+<kbd>↑</kbd> on macOS) | Back to the top |
| <kbd>Tab</kbd> / <kbd>Shift</kbd>+<kbd>Tab</kbd> | Move between the toolbar, the sidebar tabs and lists, and the page |
| <kbd>F11</kbd> (<kbd>⌃</kbd>+<kbd>⌘</kbd>+<kbd>F</kbd> on macOS) | Full screen |

On macOS every command is also in the menu bar (File, Edit, View, Go), with its shortcut.

## Accessibility

- Every control has a name and a role for screen readers (VoiceOver, Narrator, Orca) and can be reached with the
  keyboard, with a visible focus ring. The outline and file lists work with the arrow keys, <kbd>Home</kbd>/<kbd>End</kbd>
  and <kbd>Return</kbd>.
- Text and controls meet WCAG 2.2 AA contrast in both themes.
- Follows the system settings: Reduce Motion (no animations, instant scrolling), Increase Contrast (stronger borders and
  secondary text) and Reduce Transparency (solid window chrome on macOS and Windows).
- CI checks it on every change: an axe-core audit of the rendered page in both themes (`npm run test:a11y`), a contrast
  test of the window colors (`npm test`), and the app walking its own accessibility tree on macOS and Windows
  (`HOLOTEXT_A11Y_CHECK=1 holotext FILE` exits non-zero if a control is unnamed or unreachable by keyboard).
  Automated checks catch about half of the problems; the rest needs testing with a screen reader.

## Command line

```sh
holotext [FILE] [--theme dark|light]
```

## Build from source

Needs CMake 3.21+, a C++20 compiler and Qt 6.8 or newer with Qt WebEngine, Qt WebChannel and Qt SVG.

```sh
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release   # add -DCMAKE_PREFIX_PATH=/path/to/qt if needed
cmake --build build
ctest --test-dir build                                    # C++ unit tests
./build/holotext README.md                                # Linux
./build/Holotext.app/Contents/MacOS/Holotext README.md    # macOS
```

A build tree finds `data/` in the source folder, so it runs without installing.

- **Flatpak**: `flatpak-builder --user --install --force-clean --install-deps-from=flathub build-dir packaging/flatpak/io.github.esteban_plaza.holotext.yml`
- **Windows installer**: from a Visual Studio developer shell with Qt on the path, `pwsh scripts/windows_package.ps1 -BuildDir build -Version v0.2.0` (needs Inno Setup 6).
- **Fluent preview on Linux/macOS**: configure with `-DHOLOTEXT_FLUENT_PREVIEW=ON` and run with `HOLOTEXT_FLUENT=1`.
- **macOS disk image**: `scripts/macos_package.sh build Holotext.dmg` (use the official Qt from the Qt installer or `aqt`; Homebrew's Qt doesn't produce a self-contained bundle).
- **Renderer tests**: `npm ci && npm test` (Node 20+).

## How it's built

| Part | Where |
|---|---|
| Window, sidebar, top bar, find bar (QML) | `qml/` |
| File loading, live reload, recent files, link routing (C++) | `src/document.*`, `src/core.*` |
| Markdown → HTML, Mermaid, KaTeX, highlight.js (runs in QtWebEngine) | `data/web/` |
| macOS window material | `src/macglass.mm` |
| Windows Mica backdrop | `src/winmica.cpp` |
| Windows Fluent chrome (file-selector variants, loaded only on Windows) | `qml/+fluent/` |
| Flatpak and macOS packaging | `packaging/` |

The page talks to the app through a QWebChannel object named `bridge` (`src/bridge.*`).

## Dependencies and Renovate

The browser libraries in `data/web/vendor` are committed so the app works offline. Their versions are
pinned in `package.json`; `npm ci && npm run vendor` regenerates the folder, and CI fails if the two
don't match.

Renovate runs as a GitHub Actions workflow (`.github/workflows/renovate.yml`, Mondays and on demand).
It opens pull requests for:

- the bundled web libraries (the PR already includes the regenerated `data/web/vendor`),
- GitHub Actions,
- the Qt versions used by the macOS and Windows builds.

**Automatic releases.** Minor, patch and digest updates merge themselves: `main` is protected and requires
every CI check (Checks, macOS, Windows and both Flatpaks), so GitHub merges the pull request only when
they all pass. Each merged update then triggers `.github/workflows/auto-release.yml`, which bumps the
minor version (`scripts/bump_version.sh`), tags it and lets CI publish the release with every build.
Major updates are left open for review.

It needs a repository secret named `RENOVATE_TOKEN`: a fine-grained personal access token for this
repository with read and write access to Contents, Pull requests, Workflows and Issues. The Flatpak runtime
(`runtime-version` in the manifest and the `kde-6.10` CI image) is bumped by hand, both together.

## Releases

CI (`.github/workflows/ci.yml`) builds and tests on every push and pull request: the Flatpak bundle on
Linux (x86_64, plus aarch64 when the repository is public), the disk image on macOS (Apple Silicon) and the
installer on Windows (x64).
Builds go straight into the release as assets, so they use no Actions artifact storage.

To publish a release:

1. Set the new version in `CMakeLists.txt` (`project(holotext VERSION …)`) and add a `<release>` line to
   `packaging/flatpak/io.github.esteban_plaza.holotext.metainfo.xml`.
2. Commit, then tag and push: `git tag v0.2.0 && git push origin main v0.2.0`.

The tag's workflow checks that the versions match, builds both platforms and publishes a GitHub release
with the `.flatpak`, the `.dmg`, the Windows `setup.exe` and `SHA256SUMS.txt`.

**macOS signing (optional).** Without secrets the app gets an ad-hoc signature. To sign and notarize, add
these repository secrets: `MACOS_CERTIFICATE` (base64 `.p12` of a Developer ID Application certificate),
`MACOS_CERTIFICATE_PASSWORD`, `MACOS_SIGN_IDENTITY` (for example `Developer ID Application: Name (TEAMID)`),
`APPLE_ID`, `APPLE_TEAM_ID` and `APPLE_APP_PASSWORD` (an app-specific password).

## License

MIT. Bundled libraries keep their own licenses: markdown-it (MIT), Mermaid (MIT), KaTeX (MIT),
highlight.js (BSD-3-Clause), Inter and JetBrains Mono (SIL OFL 1.1).
