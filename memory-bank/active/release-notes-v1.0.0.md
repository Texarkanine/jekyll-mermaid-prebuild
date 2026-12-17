# 1.0.0

`output.mode: inline` embeds the rendered SVG in the page. `file` stays the default and writes SVG files under `output.dir`. Inline `auto` embeds both the light and the dark SVG.

Each inline diagram gets a scoped `jmp-` SVG `id`. Repeated identical diagrams in the same document receive numbered suffixes (`-2`, `-3`, and so on) so their root IDs stay unique within that document.

## Breaking changes

- `mermaid_prebuild.output_dir` is not read. Set the directory with `output.dir`. The old key has no alias and produces no warning.
- Figure classes are `jmp-diagram`, `jmp-diagram__light`, and `jmp-diagram__dark`. Selectors written for `mermaid-diagram` no longer match. Update site CSS to the new class names.

## Releasing 1.0.0

This repository sets `bump-minor-pre-major` to true. A `feat!:` commit marks the changelog as breaking, and from 0.7.0 Release Please would still propose 0.8.0. The commit that should ship as 1.0.0 needs both the breaking marker and this footer:

```
feat!: describe the break

Release-As: 1.0.0
```

## Migrating `_config.yml`

If you set `mermaid_prebuild.output_dir`, replace that key with `output.dir`. If you never set it, leave the config alone.

Before:

```yaml
mermaid_prebuild:
  output_dir: assets/svg
```

After:

```yaml
mermaid_prebuild:
  output:
    dir: assets/svg
```
