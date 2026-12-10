# Jekyll Mermaid Prebuild

[![Gem Version](https://badge.fury.io/rb/jekyll-mermaid-prebuild.svg)](https://rubygems.org/gems/jekyll-mermaid-prebuild)
[![code coverage](https://codecov.io/gh/Texarkanine/jekyll-mermaid-prebuild/graph/badge.svg)](https://codecov.io/gh/Texarkanine/jekyll-mermaid-prebuild)

Pre-render [Mermaid](https://mermaid.js.org/) diagrams to static SVG during `jekyll build`. Visitors get crisp diagrams without downloading the ~2 MB `mermaid.js` client library.

## Features

- Converts top-level Mermaid code blocks (`` ``` `` or `~~~`) to SVG at build time and leaves nested documentation examples untouched
- Delivers diagrams as linked SVG files (`file` mode) or embedded `<svg>` markup (`inline` mode)
- Supports `light`, `dark`, and automatic `prefers-color-scheme` switching
- Caches rendered SVGs so unchanged diagrams skip `mmdc`
- Prevents label clipping, misalignment, and emoji truncation across browsers

## Prerequisites

- Ruby 3.3 or newer
- Jekyll 4.0 or newer
- [mermaid-cli](https://github.com/mermaid-js/mermaid-cli) (`mmdc`) on `PATH`:

  ```bash
  npm install -g @mermaid-js/mermaid-cli
  mmdc --version
  ```

On Debian, Ubuntu, or WSL, headless Chromium may also need shared libraries; see [Puppeteer Cannot Launch Headless Chrome](#puppeteer-cannot-launch-headless-chrome) if `mmdc` fails to start.

## Installation

1. Add `jekyll-mermaid-prebuild` to the `:jekyll_plugins` group in your `Gemfile`:

   ```ruby
   group :jekyll_plugins do
     gem "jekyll-mermaid-prebuild"
   end
   ```

2. Install the gem:

   ```bash
   bundle install
   ```

3. Build your site:

   ```bash
   bundle exec jekyll build
   ```

## Usage

Write standard Mermaid fenced code blocks in your Markdown:

~~~markdown
```mermaid
flowchart LR
  A[Start] --> B{Decision}
  B -->|Yes| C[OK]
  B -->|No| D[Cancel]
```
~~~

By default, the plugin renders each block to `assets/svg/` and replaces it with a clickable image inside `<figure class="jmp-diagram">`. Mermaid blocks nested inside outer fences stay as literal code.

## Configuration

Add a `mermaid_prebuild` block to `_config.yml`. Every setting has a default, so include only the keys you want to change:

```yaml
mermaid_prebuild:
  enabled: true                  # true (default) | false
  output:
    mode: file                   # file (default) | inline
    dir: assets/svg              # default: assets/svg; used only when mode is file
  prefers-color-scheme:
    mode: light                  # light (default) | dark | auto
    background-color:
      light: white               # default: white; use transparent to inherit page background
      dark: black                # default: black
  postprocessing:
    text_centering: true         # default: true; centers diagram label text
    overflow_protection: true    # default: true; prevents label clipping
    edge_label_padding: 0        # default: 0 (off); extra SVG user units on edge labels (try 4-8)
    emoji_width_compensation: {} # default: {}; e.g. { flowchart: true } for Linux/WSL builds
```

The sections below cover the non-obvious options.

### Output Mode

`output.mode` controls how rendered SVGs reach the page.

| Mode | HTML output | Files copied to `_site` | Best for |
|------|-------------|-------------------------|----------|
| `file` (default) | Linked `<img>` inside `<figure class="jmp-diagram">` | Yes, under `output.dir` | Smaller HTML pages, browser caching across pages, clickable full-size SVGs |
| `inline` | `<svg>` embedded inside `<figure class="jmp-diagram">` | None | Styling diagrams with site CSS, selectable text, clickable Mermaid links, zero extra requests |

#### Styling Diagrams with CSS

Every diagram is wrapped in `<figure class="jmp-diagram">`. In `file` mode, that figure contains a linked image:

```html
<figure class="jmp-diagram">
  <a href="/assets/svg/abc12345.svg">
    <img src="/assets/svg/abc12345.svg" alt="Mermaid Diagram">
  </a>
</figure>
```

In `auto` color-scheme mode, light and dark variants live inside `.jmp-diagram__light` and `.jmp-diagram__dark`.

To theme a single inline SVG with your site's own CSS, use `output.mode: inline` with `prefers-color-scheme.mode: light` and `transparent` as the light background:

```yaml
mermaid_prebuild:
  output:
    mode: inline
  prefers-color-scheme:
    mode: light
    background-color:
      light: transparent
```

Then style `figure.jmp-diagram` and its descendant SVG elements in your stylesheet.

#### Inline Mode with `auto`

Combining `output.mode: inline` with `prefers-color-scheme.mode: auto` embeds both the light SVG and the dark SVG in the page and switches between them with `@media (prefers-color-scheme: dark)`. This requires no custom CSS, at the cost of roughly double the inline SVG markup per diagram.

#### Inline Caveats

- **Multi-document pages:** Inline SVG IDs are deduplicated within each document, not across documents. If a layout prints multiple full posts on one HTML page and two posts contain byte-identical diagrams, those two SVGs will share an `id`.
- **DOM trust:** `inline` mode places rendered SVG markup directly in the page DOM, with the same trust model as any other HTML you author.

### Color Scheme

`prefers-color-scheme` controls the Mermaid theme and each chart's background color.

| `mode` | Behavior |
|--------|----------|
| `light` (default) | Renders one SVG with Mermaid's default light theme. |
| `dark` | Renders one SVG with Mermaid's dark theme. |
| `auto` | Renders both light and dark SVGs and shows the one matching the visitor's `prefers-color-scheme`. Uncached diagrams run `mmdc` twice. |

Use `prefers-color-scheme.background-color.light` (default `white`) and `dark` (default `black`) to override each variant's background. Any standard CSS color value works, including hex (`"#090909"`), `rgb(...)`, `rgba(0, 0, 0, 0)`, and `transparent`.

### Post-Processing

`text_centering` and `overflow_protection` are enabled by default so diagram labels stay centered and unclipped when visitors' browsers measure text differently from headless Chromium. Set either to `false` only if it clashes with your own CSS.

#### Edge Label Padding

Off by default (`edge_label_padding: 0`). Edge labels sit inside opaque background boxes, so labels that render wider in the viewing browser can spill past the box edge even with overflow protection on. Set a positive number (start with `4` to `8`) to widen edge-label boxes across all diagram types.

#### Emoji Width Compensation

Headless Chromium [undermeasures emoji widths](https://stackoverflow.com/q/42016125) on Linux and Windows, clipping emoji node labels. Enable this option per diagram type to pad emoji labels during `mmdc` rendering without cluttering your Markdown source with `&nbsp;` entities.

- **Enable** on Linux or Windows builds when emoji node labels clip.
- **Skip** on macOS builds (macOS measures emoji accurately, so padding over-widens nodes).

Automatic compensation applies when:

1. The diagram is a `flowchart` or `graph`.
2. Emoji node labels use double quotes: `A["🔧 Code"]`, not `A[🔧 Code]`.
3. Multi-line labels use `<br>` (or `<br/>` / `<br />`) for line breaks.

Other labels pass through unchanged; for unsupported syntax (such as backtick markdown strings), add `&nbsp;` directly in the label.

```yaml
mermaid_prebuild:
  postprocessing:
    emoji_width_compensation:
      flowchart: true
```

## Caching

Rendered SVGs are cached in `.jekyll-cache/jekyll-mermaid-prebuild/`. Cache entries invalidate automatically when diagram source or rendering options change.

To clear the cache:

```bash
rm -rf .jekyll-cache/jekyll-mermaid-prebuild/
```

## Troubleshooting

### `mmdc` Not Found

Install `@mermaid-js/mermaid-cli` globally and confirm it is on `PATH`:

```bash
npm install -g @mermaid-js/mermaid-cli
mmdc --version
```

### Puppeteer Cannot Launch Headless Chrome

On Debian, Ubuntu, or WSL, install the shared libraries required by Puppeteer's headless Chromium:

```bash
sudo apt-get update
sudo apt-get install -y libgbm1 libasound2 libatk1.0-0 \
  libatk-bridge2.0-0 libcups2 libdrm2 libxcomposite1 \
  libxdamage1 libxfixes3 libxrandr2 libxkbcommon0 \
  libpango-1.0-0 libcairo2 libnss3 libnspr4
```

### Diagrams Not Converting

1. Check the Jekyll build output for `MermaidPrebuild:` warnings or errors.
2. Run `mmdc -i test.mmd -o test.svg` directly to confirm `mmdc` works outside Jekyll.
3. Clear the cache with `rm -rf .jekyll-cache/jekyll-mermaid-prebuild/` and rebuild.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for local development setup, testing, and mutation-testing guidelines.
