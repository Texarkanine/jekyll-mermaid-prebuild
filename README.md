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

Use `mmdc` 11.14.0 or newer. Older Mermaid leaves sequence, journey, and timeline marker ids unprefixed (`arrowhead`, `filled-head`, and `crosshead`), so an inline `auto` diagram, or two of those diagrams on one page, can attach arrows to the other copy.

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

#### Inline Caveats

- **Multi-document pages:** Inline SVG IDs are deduplicated within each document, not across documents. If a layout prints multiple full posts on one HTML page and two posts contain byte-identical diagrams, those two SVGs will share an `id`.
- **DOM trust:** `inline` mode places rendered SVG markup directly in the page DOM, with the same trust model as any other HTML you author.

### Color Scheme

`prefers-color-scheme` controls the Mermaid theme and each chart's background color.

| `mode` | Behavior |
|--------|----------|
| `light` (default) | Renders one SVG with Mermaid's default light theme. |
| `dark` | Renders one SVG with Mermaid's dark theme. |
| `auto` | Renders both light and dark SVGs and shows the one matching the visitor's `prefers-color-scheme`. Uncached diagrams run `mmdc` twice, and `inline` mode embeds both SVGs in the page. |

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

## Styling Diagrams with CSS

Every diagram is wrapped in `<figure class="jmp-diagram">` regardless of configuration. Put outer layout, spacing, border, and alignment rules on `figure.jmp-diagram`:

```css
figure.jmp-diagram {
  margin: 1.5rem 0;
  text-align: center;
}
```

The elements inside `<figure class="jmp-diagram">` depend on your `output.mode` and `prefers-color-scheme.mode`. See the section below that matches your `_config.yml`.

### File Mode with Light or Dark

With `output.mode: file` and `prefers-color-scheme.mode: light` or `dark` — the default setup — each figure contains a linked `<img>`:

```html
<figure class="jmp-diagram">
  <a href="/assets/svg/abc12345.svg"><img src="/assets/svg/abc12345.svg" alt="Mermaid Diagram"></a>
</figure>
```

- Target `figure.jmp-diagram img` for image sizing (such as `max-width: 100%` and `height: auto`) and `figure.jmp-diagram a` for link styles.
- Because the browser loads the SVG through `<img>`, page CSS cannot style shapes or text inside the diagram. Set diagram colors with `prefers-color-scheme` in `_config.yml`, or switch to `output.mode: inline` to style internal SVG elements.

### File Mode with Auto

With `output.mode: file` and `prefers-color-scheme.mode: auto`, the figure contains two linked images — `<a class="jmp-diagram__light">` and `<a class="jmp-diagram__dark">` — plus a `<style>` block that toggles them with `@media (prefers-color-scheme: dark)`:

```html
<figure class="jmp-diagram">
  <style>
    .jmp-diagram__light { display: inline; }
    .jmp-diagram__dark { display: none; }
    @media (prefers-color-scheme: dark) {
      .jmp-diagram__light { display: none; }
      .jmp-diagram__dark { display: inline; }
    }
  </style>
  <a class="jmp-diagram__light" href="/assets/svg/abc12345.svg"><img src="/assets/svg/abc12345.svg" alt="Mermaid Diagram"></a>
  <a class="jmp-diagram__dark" href="/assets/svg/abc12345-dark.svg"><img src="/assets/svg/abc12345-dark.svg" alt="Mermaid Diagram"></a>
</figure>
```

- Target `figure.jmp-diagram img` for sizing rules shared by both variants, or `.jmp-diagram__light img` and `.jmp-diagram__dark img` for variant-specific styles.
- Avoid setting `display` on `.jmp-diagram__light` or `.jmp-diagram__dark` unconditionally, or both links will render at once.

### Inline Mode with Light or Dark

With `output.mode: inline` and `prefers-color-scheme.mode: light` or `dark`, the `<svg>` is a direct child of `<figure class="jmp-diagram">`:

```html
<figure class="jmp-diagram">
  <svg id="jmp-abc12345" ...>...</svg>
</figure>
```

- Target `figure.jmp-diagram > svg` for diagram sizing and descendant SVG selectors (such as `.node rect`, `.edgePath path`, or `text`) for colors and typography.
- To theme a single inline SVG entirely with your site's CSS — including custom light/dark themes or CSS variables — render one light diagram with a transparent background:

  ```yaml
  mermaid_prebuild:
    output:
      mode: inline
    prefers-color-scheme:
      mode: light
      background-color:
        light: transparent
  ```

### Inline Mode with Auto

With `output.mode: inline` and `prefers-color-scheme.mode: auto`, the light and dark `<svg>` elements sit inside `<div class="jmp-diagram__light">` and `<div class="jmp-diagram__dark">`, toggled by `@media (prefers-color-scheme: dark)`:

```html
<figure class="jmp-diagram">
  <style>
    .jmp-diagram__light { display: block; }
    .jmp-diagram__dark { display: none; }
    @media (prefers-color-scheme: dark) {
      .jmp-diagram__light { display: none; }
      .jmp-diagram__dark { display: block; }
    }
  </style>
  <div class="jmp-diagram__light"><svg id="jmp-abc12345" ...>...</svg></div>
  <div class="jmp-diagram__dark"><svg id="jmp-abc12345-dark" ...>...</svg></div>
</figure>
```

- This switches between Mermaid's light and dark themes automatically without custom CSS, at the cost of roughly double the inline SVG markup per diagram.
- Target `figure.jmp-diagram svg` for rules shared across both themes, or scope overrides to `.jmp-diagram__light svg` and `.jmp-diagram__dark svg`.
- Avoid overriding `display` on `.jmp-diagram__light` or `.jmp-diagram__dark` unconditionally so the inactive variant stays hidden.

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
