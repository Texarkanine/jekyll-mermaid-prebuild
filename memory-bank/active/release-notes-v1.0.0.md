# 1.0.0

`output.mode: inline` embeds the rendered SVG in the page. `file` stays the default and writes SVG files under `output.dir`. The two settings are independent of `prefers-color-scheme`. Inline `auto` embeds both the light and the dark SVG.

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

The script rewrites only the `mermaid_prebuild.output_dir` key to `output.dir`. Comments, indentation, and every other key stay put. If the key is already gone, the script does nothing. A flow-style mapping, a tab indent, a non-scalar value, or a config that already has both `output` and `output_dir` is left unchanged and the script exits with an error.

<details>
<summary>Rewrite <code>output_dir</code> to <code>output.dir</code></summary>

Save the script as `migrate_mermaid_output_dir.rb` and run it on the site config:

```bash
ruby migrate_mermaid_output_dir.rb _config.yml
```

```ruby
#!/usr/bin/env ruby
# frozen_string_literal: true

# Rewrite mermaid_prebuild.output_dir to output.dir in a Jekyll _config.yml.
# Only that key's token changes. Comments, indentation, and other keys stay.
# Flow-style mappings and other shapes this script does not understand are
# left untouched, and the script exits with an error.

require "psych"

def fail!(message)
  warn "migrate_mermaid_output_dir: #{message}"
  exit 1
end

def note(message)
  warn "migrate_mermaid_output_dir: #{message}"
end

def named_scalar?(node, name)
  node.is_a?(Psych::Nodes::Scalar) && node.value == name
end

path = ARGV.fetch(0) do
  warn "usage: ruby migrate_mermaid_output_dir.rb _config.yml"
  exit 1
end

source = File.read(path)

begin
  document = Psych.parse(source)
rescue Psych::SyntaxError => e
  fail!("could not parse #{path}: #{e.message}")
end

unless document.is_a?(Psych::Nodes::Document)
  note("no YAML document in #{path}; nothing to do")
  exit 0
end

root = document.children.first
unless root.is_a?(Psych::Nodes::Mapping)
  note("no top-level mapping in #{path}; nothing to do")
  exit 0
end

if root.style == Psych::Nodes::Mapping::FLOW
  fail!("#{path} starts with a flow mapping; rewrite mermaid_prebuild as a block and run again. File unchanged.")
end

plugin_key = nil
plugin = nil
root.children.each_slice(2) do |key, value|
  next unless named_scalar?(key, "mermaid_prebuild")

  plugin_key = key
  plugin = value
end

if plugin.nil?
  note("no mermaid_prebuild key in #{path}; nothing to do")
  exit 0
end

unless plugin.is_a?(Psych::Nodes::Mapping)
  fail!("mermaid_prebuild is not a mapping. File unchanged.")
end

if plugin.style == Psych::Nodes::Mapping::FLOW
  fail!("mermaid_prebuild is a flow mapping. Rewrite it as a block mapping and run again. File unchanged.")
end

output_dir_pairs = []
output_key = nil
plugin.children.each_slice(2) do |key, value|
  output_dir_pairs << [key, value] if named_scalar?(key, "output_dir")
  output_key = key if named_scalar?(key, "output")
end

if output_dir_pairs.empty?
  note("no mermaid_prebuild.output_dir key in #{path}; nothing to do")
  exit 0
end

if output_dir_pairs.length > 1
  fail!("more than one mermaid_prebuild.output_dir key. File unchanged.")
end

output_dir_key, output_dir_value = output_dir_pairs.first

if output_key
  fail!("mermaid_prebuild has both output and output_dir. File unchanged.")
end

unless output_dir_value.is_a?(Psych::Nodes::Scalar)
  fail!("mermaid_prebuild.output_dir is not a plain value. File unchanged.")
end

unless output_dir_key.start_line == output_dir_key.end_line && plugin_key.start_line == plugin_key.end_line
  fail!("a key spans more than one line. File unchanged.")
end

indent_unit = output_dir_key.start_column - plugin_key.start_column
if indent_unit <= 0
  fail!("could not tell how mermaid_prebuild is indented. File unchanged.")
end

newline = source.include?("\r\n") ? "\r\n" : "\n"
lines = source.split(/\r?\n/, -1)
line = lines.fetch(output_dir_key.start_line).dup
prefix = line[0...output_dir_key.start_column]
if prefix.include?("\t")
  fail!("tab indentation is not rewritten. File unchanged.")
end

token = line[output_dir_key.start_column...output_dir_key.end_column]
unless ["output_dir", '"output_dir"', "'output_dir'"].include?(token)
  fail!("expected output_dir at line #{output_dir_key.start_line + 1}, found #{token.inspect}. File unchanged.")
end

dir_column = output_dir_key.start_column + indent_unit
replacement = "output:#{newline}#{' ' * dir_column}dir"
line[output_dir_key.start_column...output_dir_key.end_column] = replacement
lines[output_dir_key.start_line] = line

File.write(path, lines.join(newline))
note("rewrote mermaid_prebuild.output_dir to output.dir in #{path}")
```

</details>
