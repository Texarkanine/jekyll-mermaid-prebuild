# SVG Rendering and Post-Processing

This plugin shells out to `mmdc` (headless Chromium via Puppeteer) and then post-processes the resulting SVG before caching it. Several post-processing steps exist specifically to work around `mmdc`, Mermaid, and headless Chromium quirks.

## Scoped SVG IDs and Per-Document Deduplication

By default, `mmdc` gives every rendered diagram `id="my-svg"` and scopes all Mermaid `<style>` rules and `url(#...)` definitions to `#my-svg`. Inlining multiple diagrams on one page causes style clobbering and broken marker/gradient references.

To prevent collisions, `Generator` renders every SVG with `mmdc -I jmp-<stem>`:

- Light or single-mode diagrams use `jmp-<digest>`.
- Dark variants in `prefers-color-scheme.mode: auto` use `jmp-<digest>-dark`.
- Repeated byte-identical diagrams within one document in `output.mode: inline` receive numbered stems (`jmp-<digest>-2`, `jmp-<digest>-3`, and so on) allocated by `Processor#render_stem` in document order.
- `output.mode: file` never appends occurrence suffixes because multiple `<img>` tags can safely reference one external `.svg` file.

Occurrence counting is scoped to a single `Processor#process_content` call (one document or page). If a site layout renders multiple full documents onto one HTML page (for example, an archive page showing full post bodies), identical diagrams from two different documents are not deduplicated against each other.

Upstream Mermaid still emits some unprefixed internal element IDs (such as `actor0`, `Bob`, or `L_A_B_0`) even when `-I` is passed. From Mermaid 11.14.0 on, none of its `url(#...)` references or CSS selectors target those ids. Older Mermaid leaves sequence, journey, and timeline marker ids (`arrowhead`, `filled-head`, `crosshead`) unprefixed and references them with `url(#...)`. Inline `auto`, or two of those diagrams in one document, can then attach arrows to the other copy. `mmdc` 11.14.0 is the first CLI release whose Mermaid dependency includes that prefix.

## Root SVG Background Rewrite

`mmdc` always writes `background-color: white` inside the root `<svg style="...">` attribute, even when invoked with `-t dark`. Because an inline `style` attribute beats author stylesheets, `SvgPostProcessor.apply_root_svg_background` rewrites that token in place using `prefers-color-scheme.background-color.light` or `dark`. Setting `transparent` clears the white fill so site CSS controls the background without `!important`.

## Cross-Browser `<foreignObject>` Text Fixes

When `mmdc` renders a diagram, headless Chromium measures labels with `getBoundingClientRect()` and fixes each `<foreignObject>` to that exact width. Different build and viewing environments measure the same text differently (often by 7–22%), which can shift or clip labels.

### Text Centering

Mermaid sets `text-align: center` on SVG `<g>` elements, which does not center HTML inside `<foreignObject>`. When `postprocessing.text_centering` is enabled (default), `SvgPostProcessor.ensure_text_centering` injects a scoped rule inside the SVG's `<style>` block:

```css
#jmp-<stem> foreignObject > div { display: block !important; text-align: center }
```

The injection is idempotent and scoped to `#jmp-<stem>` so it never leaks onto other page elements when inlined.

### Overflow Protection

SVG `<foreignObject>` elements default to `overflow: hidden`, silently truncating any label that renders wider in the viewing browser than in headless Chromium. When `postprocessing.overflow_protection` is enabled (default), `SvgPostProcessor.ensure_foreignobject_overflow` injects:

```css
#jmp-<stem> foreignObject { overflow: visible }
```

This prevents clipping on both node and edge labels while staying scoped to that SVG.

### Edge Label Padding

Edge labels have opaque background rectangles, so `overflow: visible` alone lets wider text spill past the background edge. When `postprocessing.edge_label_padding` is positive, `SvgPostProcessor.apply` widens every edge-label `<foreignObject>` `width` attribute by that many SVG user units across all diagram types.

## Emoji Width Compensation

Headless Chromium [undermeasures emoji glyph widths](https://stackoverflow.com/q/42016125) on Linux and Windows, clipping emoji node labels inside generated SVGs. `EmojiCompensator` is a targeted workaround that appends invisible `&nbsp;` entities to emoji-containing node labels only on the `mmdc` render path, keeping the author's Markdown clean for GitHub preview, IDEs, and mermaid.live.

The compensator matches Mermaid flowchart/graph node labels via regex (`A["🔧 Code"]` and similar quoted forms). For multi-line labels separated by `<br>` (or `<br/>` / `<br />`), it measures visual line lengths and pads only the longest line when that line contains emoji. If the longest line has no emoji, Puppeteer already allocates enough width and no padding is added.
