# Caching

Rendered SVGs are cached under `.jekyll-cache/jekyll-mermaid-prebuild/` keyed by an 8-character MD5 hex digest computed in `Processor#digest_string_for_cache` and `DigestCalculator.content_digest`.

## Cache Key Inputs

Every setting that changes cached SVG bytes is included in the digest input:

- Diagram source (after optional `EmojiCompensator` padding)
- `prefers-color-scheme.mode`
- `prefers-color-scheme.background-color.light` and `dark`
- `svg_id=jmp` (distinguishes scoped v1.0+ SVGs from pre-v1.0 caches)
- `postprocessing.text_centering` (included when disabled)
- `postprocessing.overflow_protection` (included when disabled)
- `postprocessing.edge_label_padding` (included when positive)

## Sharing Between `file` and `inline` Modes

Because both modes render the same scoped `jmp-<stem>` SVG bytes, `output.mode` is intentionally omitted from the cache digest:

- Switching between `output.mode: file` and `output.mode: inline` reuses cached SVGs for distinct diagrams with zero extra `mmdc` invocations.
- In `prefers-color-scheme.mode: auto`, each diagram caches two files: `<digest>.svg` and `<digest>-dark.svg`.
- In `output.mode: inline`, repeated byte-identical diagrams within one document cache separate `<digest>-2.svg`, `<digest>-3.svg`, … (and `-dark` counterparts in `auto` mode) so each inline `<svg>` gets a unique scoped `id`.
