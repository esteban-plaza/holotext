---
title: holotext showcase
---

# Welcome to holotext

**holotext** is a Markdown and PDF viewer for Linux, macOS and Windows built with Qt 6 and QML. This page shows what it renders. Edit the file in any editor and the view **reloads live**, keeping your scroll position.

> [!TIP]
> Press <kbd>Ctrl</kbd> + <kbd>F</kbd> to search, <kbd>Ctrl</kbd> + <kbd>T</kbd> to switch themes and <kbd>Ctrl</kbd> + <kbd>B</kbd> to show the outline sidebar.

## Mermaid diagrams

Click any diagram (or **Expand**) to open it full screen with pan and zoom.

### Flowchart

```mermaid
flowchart LR
    A([Markdown file]) --> B{Changed?}
    B -- yes --> C[Parse with markdown-it]
    B -- no --> W[Watch]
    W --> B
    C --> D[Highlight code]
    C --> E[Render Mermaid]
    C --> F[Typeset math]
    D & E & F --> G[[Beautiful page]]
```

### Sequence diagram

```mermaid
sequenceDiagram
    autonumber
    participant U as You
    participant E as Editor
    participant V as holotext
    U->>E: Save README.md
    E-->>V: file changed
    V->>V: Re-render, keep scroll
    V-->>U: Updated preview ✨
    Note over V: Diagrams follow the theme
```

### Class diagram

```mermaid
classDiagram
    class MainWindow {
        +open_file(path)
        +toggle_theme()
        +export_pdf()
    }
    class Bridge {
        +outlineReady(json)
        +openLink(href)
    }
    class Page {
        +acceptNavigationRequest()
    }
    MainWindow --> Bridge : QWebChannel
    MainWindow --> Page
```

### State, Gantt & pie

```mermaid
stateDiagram-v2
    [*] --> Welcome
    Welcome --> Reading : open file
    Reading --> Reading : file saved
    Reading --> Welcome : Ctrl+W
    Reading --> [*]
```

```mermaid
gantt
    title Release plan
    dateFormat  YYYY-MM-DD
    section Viewer
    Rendering engine   :done,    a1, 2026-09-01, 10d
    Mermaid theming    :done,    a2, after a1, 6d
    section Polish
    Outline & search   :active,  b1, 2026-09-20, 8d
    PDF export         :         b2, after b1, 5d
```

```mermaid
pie showData
    title Time spent reading docs
    "Diagrams" : 42
    "Code" : 28
    "Prose" : 20
    "Tables" : 10
```

### Mind map

```mermaid
mindmap
  root((holotext))
    Rendering
      markdown-it
      highlight.js
      KaTeX
    Diagrams
      Flowcharts
      Sequences
      Gantt
    Comfort
      Live reload
      Dark & light
      Outline
```

## Code

```python
from pathlib import Path

def headings(md: Path) -> list[str]:
    """Return every ATX heading in a Markdown file."""
    return [line.lstrip("# ").strip()
            for line in md.read_text().splitlines()
            if line.startswith("#")]
```

```rust
fn main() {
    let langs = ["rust", "python", "typescript"];
    for (i, lang) in langs.iter().enumerate() {
        println!("{i}: {lang} is highlighted");
    }
}
```

```bash
holotext README.md --theme light
```

Inline code looks like `const answer = 42;`.

## Callouts

> [!NOTE]
> Useful information that users should know, even when skimming.

> [!IMPORTANT]
> Key information users need to know.

> [!WARNING]
> Urgent info that needs immediate attention.

> [!CAUTION]
> Negative potential consequences of an action.

> A plain blockquote still looks good, too.
> — someone, probably

## Tables

| Feature | Supported | Notes |
|:--|:--:|--:|
| GitHub-flavored tables | ✅ | alignment too |
| Task lists | ✅ | read-only |
| Footnotes | ✅ | see below[^1] |
| Math | ✅ | KaTeX |
| Emoji shortcodes | ✅ | :rocket: :sparkles: |

## Lists

- [x] Render Markdown
- [x] Draw Mermaid diagrams
- [ ] Take over the world

1. Ordered lists
2. With **bold**, *italic*, ~~strikethrough~~ and ==highlights==
   - Nested bullets
   - And [links](https://commonmark.org)

## Math

Euler's identity $e^{i\pi} + 1 = 0$ inline, and a display equation:

$$
\int_{-\infty}^{\infty} e^{-x^2}\,dx = \sqrt{\pi}
$$

## Details

<details>
<summary>Click to expand</summary>

Hidden content, revealed on demand.

</details>

---

[^1]: Footnotes are collected at the bottom of the page.
