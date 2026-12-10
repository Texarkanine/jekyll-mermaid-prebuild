# Jekyll Mermaid Prebuild

[![Gem Version](https://badge.fury.io/rb/jekyll-mermaid-prebuild.svg)](https://rubygems.org/gems/jekyll-mermaid-prebuild)
[![code coverage](https://codecov.io/gh/Texarkanine/jekyll-mermaid-prebuild/graph/badge.svg)](https://codecov.io/gh/Texarkanine/jekyll-mermaid-prebuild)

Pre-render [Mermaid](https://mermaid.js.org/) diagrams to static SVG during `jekyll build`. Visitors get crisp diagrams without downloading the ~2 MB `mermaid.js` client library.

## Features

- Converts top-level Mermaid code blocks (`` ``` `` or `~~~`) to SVG at build time and leaves nested documentation examples as literal code
- Delivers diagrams as linked SVG files (`file` mode) or embedded `<svg>` markup (`inline` mode)
- Supports `light`, `dark`, and automatic `prefers-color-scheme` switching
- Caches rendered SVGs by content and configuration so unchanged diagrams skip `mmdc`
- Fixes cross-browser `<foreignObject>` centering, clipping, and emoji-width bugs

## Prerequisites

- Ruby 3.1 or newer
- Jekyll 4.0 or newer
- [mermaid-cli](https://github.com/mermaid-js/mermaid-cli) (`mmdc`) on `PATH`

### Install `mermaid-cli`

Install the CLI globally with npm:

```bash
npm install -g @mermaid-js/mermaid-cli
```

Confirm that `mmdc` runs:

```bash
mmdc --version
```

### Linux and WSL System Libraries

`mmdc` runs headless Chromium through Puppeteer. On Debian, Ubuntu, or WSL, install these shared libraries:

```bash
sudo apt-get update
sudo apt-get install -y libgbm1 libasound2 libatk1.0-0 \
  libatk-bridge2.0-0 libcups2 libdrm2 libxcomposite1 \
  libxdamage1 libxfixes3 libxrandr2 libxkbcommon0 \
  libpango-1.0-0 libcairo2 libnss3 libnspr4
```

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

3. Build your site as usual (`bundle exec jekyll build`).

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

By default, the plugin writes each rendered SVG to `assets/svg/` and replaces the code block with a linked figure:

```html
<figure class="jmp-diagram">
  <a href="/assets/svg/abc12345.svg">
    <img src="/assets/svg/abc12345.svg" alt="Mermaid Diagram">
  </a>
</figure>
```

Clicking the image opens the full-size SVG. Mermaid blocks nested inside outer fences (such as Markdown examples in documentation) stay untouched.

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
    text_centering: true         # default: true; centers text inside <foreignObject>
    overflow_protection: true    # default: true; prevents <foreignObject> label clipping
    edge_label_padding: 0        # default: 0 (off); extra SVG user units on edge labels (try 4-8)
    emoji_width_compensation: {} # default: {}; e.g. { flowchart: true } for Linux/WSL builds
```

The sections below explain the non-obvious options and tradeoffs.

### Output Mode

`output.mode` controls how rendered SVGs reach the page.

| Mode | HTML output | Files copied to `_site` | Best for |
|------|-------------|-------------------------|----------|
| `file` (default) | `<figure class="jmp-diagram">` with `<a href><img src>` | Yes, under `output.dir` | Smaller HTML pages, browser caching across pages, clickable full-size SVGs |
| `inline` | `<figure class="jmp-diagram">` containing `<svg>` directly | None | Styling diagrams with site CSS, selectable text, clickable Mermaid links, zero extra requests |

#### Styling Inline SVGs with Site CSS

To style a single SVG with your site's own CSS, use `output.mode: inline` with `prefers-color-scheme.mode: light` and a `transparent` background:

```yaml
mermaid_prebuild:
  output:
    mode: inline
  prefers-color-scheme:
    mode: light
    background-color:
      light: transparent
```

Target `figure.jmp-diagram` and its descendant SVG elements in your stylesheet. Setting `transparent` clears the inline `background-color: white` style that `mmdc` puts on every root `<svg>`, so your page background shows through without `!important`.

#### Inline Mode with `auto`

Combining `output.mode: inline` with `prefers-color-scheme.mode: auto` embeds both the light SVG and the dark SVG inside `<figure class="jmp-diagram">`, wrapped in `.jmp-diagram__light` and `.jmp-diagram__dark` containers toggled by `@media (prefers-color-scheme: dark)`.

This works with zero custom CSS, at the cost of roughly double the inline SVG markup per diagram. If you prefer smaller HTML and are willing to theme diagrams with CSS, use the single-SVG setup above instead.

#### Scoped IDs and DOM Trust

The plugin renders every SVG with `mmdc -I jmp-<digest>` (and `jmp-<digest>-dark` for dark variants in `auto` mode), scoping all Mermaid styles and `url(#...)` definitions to that diagram so multiple inline diagrams on one page do not interfere with each other. If the same diagram appears more than once in a single document in `inline` mode, later copies get numbered suffixes (`jmp-<digest>-2`, `jmp-<digest>-3`, and so on) so their `jmp-` IDs stay unique within that document.

If a site layout renders multiple full documents onto one HTML page (such as an archive page with full post bodies), identical diagrams from two different documents are not deduplicated against each other. Note also that `inline` mode places rendered SVG markup directly in the page DOM, with the same trust model as any other HTML you author.

#### Output Config Validation

`output` must be a YAML mapping. A non-mapping value or an unknown `mode` logs a warning and falls back to `file`. Setting `output.dir` alongside `output.mode: inline` logs a warning and ignores `dir`.

### Color Scheme

`prefers-color-scheme` controls the Mermaid theme (`default` or `dark`) and each SVG's root background. It must be a YAML mapping.

| `mode` | Behavior |
|--------|----------|
| `light` (default) | Renders one SVG with Mermaid's default light theme. |
| `dark` | Renders one SVG with Mermaid's dark theme (`mmdc -t dark`). |
| `auto` | Renders both `{digest}.svg` (light) and `{digest}-dark.svg` (dark), wrapped in `.jmp-diagram__light` and `.jmp-diagram__dark` with an inline `@media (prefers-color-scheme: dark)` toggle. Each uncached diagram runs `mmdc` twice. |

#### Chart Backgrounds

`mmdc` always writes `background-color: white` on the root `<svg style="...">`, even in dark mode. The plugin rewrites that property using `prefers-color-scheme.background-color.light` (default `white`) and `prefers-color-scheme.background-color.dark` (default `black`).

Any valid CSS color token works, including hex values (`"#090909"`), `rgb(...)`, `rgba(0, 0, 0, 0)`, and `transparent`. Values are validated conservatively: strings longer than 256 characters or containing quotes, angle brackets, backticks, semicolons, backslashes, or control characters are rejected with a warning and fall back to the slot default.

#### Color Scheme Config Validation

If `prefers-color-scheme` is not a YAML mapping, the plugin logs a warning and uses `mode: light` with default backgrounds. An unknown `mode` logs a warning and falls back to `light`.

### Text Rendering Fixes

When `mmdc` renders a diagram, headless Chromium measures labels with `getBoundingClientRect()` and fixes each `<foreignObject>` to that width. Different build and viewing environments measure the same text differently (often by 7–22%), which can shift or clip labels. The options under `postprocessing:` guard against this.

#### Text Centering

Enabled by default (`text_centering: true`). Mermaid sets `text-align: center` on SVG `<g>` elements, which does not center HTML inside `<foreignObject>`. The plugin injects a scoped rule (`#jmp-<id> foreignObject > div { display: block !important; text-align: center }`) inside each SVG's `<style>` block so labels stay centered across fonts. The rule is idempotent and scoped to that SVG only.

#### Overflow Protection

Enabled by default (`overflow_protection: true`). SVG `<foreignObject>` defaults to `overflow: hidden`, which silently truncates labels that measure wider in the viewing browser than in headless Chromium. The plugin injects `#jmp-<id> foreignObject { overflow: visible }` so node and edge labels are not clipped while leaving the rest of the page unaffected.

#### Edge Label Padding

Off by default (`edge_label_padding: 0`). Edge labels have opaque background boxes, so `overflow: visible` alone lets wider text spill past the background edge. Setting a positive number widens every edge-label `<foreignObject>` by that many SVG user units across all diagram types.

Enable this only if your builds produce edge labels whose text extends past their background box. Start with `4` to `8` and raise it only if needed.

### Emoji Width Compensation

Headless Chromium [undermeasures emoji glyph widths](https://stackoverflow.com/q/42016125) on Linux and Windows, which clips emoji node labels inside the generated SVG. When enabled for a diagram type, this option appends invisible `&nbsp;` padding to emoji-containing node labels before sending the source to `mmdc`.

This is a workaround for an upstream headless Chromium bug. Keeping the padding in the plugin avoids polluting your Markdown source with `&nbsp;`, which would show as visible trailing space in GitHub preview, IDE previews, and mermaid.live.

- **Enable** on Linux or Windows build environments when emoji node labels clip.
- **Skip** on macOS builds (macOS measures emoji accurately, so extra padding over-widens nodes), or if upstream Chromium fixes emoji measurement.

#### Supported Syntax

The compensator matches node labels in Mermaid source with regex, so it applies only when:

1. The diagram is a `flowchart` or `graph`.
2. Emoji node labels use double quotes: `A["🔧 Code"]`, not `A[🔧 Code]`.
3. Multi-line labels use `<br>` (or `<br/>` / `<br />`) for line breaks.

Non-matching labels pass through unchanged. For multi-line labels, only the longest line is padded when it contains emoji; if the longest line has no emoji, the box is already wide enough and no padding is added. For unsupported syntax (such as Mermaid backtick markdown strings), add `&nbsp;` manually in the diagram source.

```yaml
mermaid_prebuild:
  postprocessing:
    emoji_width_compensation:
      flowchart: true
```

## Caching

Rendered SVGs are cached in `.jekyll-cache/jekyll-mermaid-prebuild/`. Cache keys hash the diagram source (after emoji compensation) together with every option that changes SVG bytes: `prefers-color-scheme.mode`, `background-color`, `text_centering`, `overflow_protection`, `edge_label_padding`, and the `jmp-` SVG ID scheme.

- Unchanged diagrams are served from cache without calling `mmdc`.
- Changing diagram source or any output-affecting option regenerates only the affected diagrams.
- Distinct diagrams share the same cached SVG bytes between `file` and `inline` modes, so switching `output.mode` does not re-render them. Repeated byte-identical diagrams inside one document in `inline` mode cache separate `-2`, `-3`, … files for their unique IDs.

To clear the cache:

```bash
rm -rf .jekyll-cache/jekyll-mermaid-prebuild/
```

## Troubleshooting

### `mmdc` Not Found

1. Install `@mermaid-js/mermaid-cli`:

   ```bash
   npm install -g @mermaid-js/mermaid-cli
   ```

2. Confirm `mmdc` is on `PATH`:

   ```bash
   mmdc --version
   ```

### Puppeteer Cannot Launch Headless Chrome

Install the shared libraries listed under [Linux and WSL System Libraries](#linux-and-wsl-system-libraries).

### Diagrams Not Converting

1. Check the Jekyll build output for `MermaidPrebuild:` warnings or errors.
2. Run `mmdc -i test.mmd -o test.svg` directly to verify `mmdc` works outside Jekyll.
3. Clear the cache with `rm -rf .jekyll-cache/jekyll-mermaid-prebuild/` and rebuild.

## Development

1. Clone the repository and install dependencies:

   ```bash
   git clone https://github.com/Texarkanine/jekyll-mermaid-prebuild.git
   cd jekyll-mermaid-prebuild
   bundle install
   ```

2. Run the test suite:

   ```bash
   bundle exec rspec
   ```

3. Run the linter:

   ```bash
   bundle exec rubocop
   ```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines and mutation-testing rules.
