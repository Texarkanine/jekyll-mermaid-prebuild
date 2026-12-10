# Configuration Reference

Detailed validation, fallback, and HTML output contracts for `mermaid_prebuild` settings in `_config.yml`.

## Validation and Fallbacks

All invalid configurations log a `MermaidPrebuild:` warning and fall back to safe defaults rather than aborting the Jekyll build.

### `output`

- `output` must be a YAML mapping (`Hash`). Any non-mapping value logs a warning and falls back to `mode: file` and `dir: assets/svg`.
- Unknown `output.mode` values (anything other than `file` or `inline`, case-insensitive) log a warning and fall back to `file`.
- Specifying `output.dir` alongside `output.mode: inline` logs a warning and ignores `dir`.
- Leading and trailing slashes on `output.dir` are stripped and repeated internal slashes are collapsed; empty or non-string values fall back to `assets/svg`.

### `prefers-color-scheme`

- `prefers-color-scheme` must be a YAML mapping (`Hash`). Any non-mapping value logs a warning and falls back to `mode: light` with default backgrounds (`white` and `black`).
- Unknown `mode` values (anything other than `light`, `dark`, or `auto`, case-insensitive) log a warning and fall back to `light`. Omitted or blank `mode` defaults silently to `light`.
- `background-color` slot values (`light`, `dark`) are injected into the root `<svg style="...background-color:...;">` attribute and validated conservatively: strings longer than 256 characters, blank strings, or values containing quotes (`"`, `'`), angle brackets (`<`, `>`), backticks, semicolons, backslashes, or ASCII control characters are rejected with a warning and fall back to the slot default.

## Emitted HTML Contracts

All figures use hardcoded plugin-namespaced classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`).

### File Mode, Single Variant

```html
<figure class="jmp-diagram">
<a href="/assets/svg/abc12345.svg"><img src="/assets/svg/abc12345.svg" alt="Mermaid Diagram"></a>
</figure>
```

### File Mode, `auto`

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

### Inline Mode, Single Variant

```html
<figure class="jmp-diagram">
<svg id="jmp-abc12345">...</svg>
</figure>
```

### Inline Mode, `auto`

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
<div class="jmp-diagram__light"><svg id="jmp-abc12345">...</svg></div>
<div class="jmp-diagram__dark"><svg id="jmp-abc12345-dark">...</svg></div>
</figure>
```
