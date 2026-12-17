# frozen_string_literal: true

require "fileutils"

module JekyllMermaidPrebuild
  # SVG generation and caching
  class Generator
    FIGURE_CLASS = "jmp-diagram"
    LIGHT_CLASS = "jmp-diagram__light"
    DARK_CLASS = "jmp-diagram__dark"
    SVG_ID_PREFIX = "jmp"

    attr_reader :config

    # Initialize generator with configuration
    #
    # @param config [Configuration] plugin configuration
    def initialize(config)
      @config = config
    end

    # Generate SVG from mermaid source (with caching)
    #
    # @param mermaid_source [String] mermaid diagram definition
    # @param cache_key [String] digest for caching
    # @return [Hash{String => String}, nil] stem (cache filename without .svg) => absolute cache path, or nil on failure
    def generate(mermaid_source, cache_key)
      case @config.prefers_color_scheme
      when :light
        generate_one(mermaid_source, cache_key, theme: :default)
      when :dark
        generate_one(mermaid_source, cache_key, theme: :dark)
      when :auto
        generate_auto(mermaid_source, cache_key)
      end
    end

    # Build SVG URL from cache key (stem, e.g. digest or digest-dark)
    #
    # @param cache_key [String] the cache stem
    # @return [String] URL path to SVG
    def build_svg_url(cache_key)
      "/#{@config.output_dir}/#{cache_key}.svg"
    end

    # Build figure HTML for a diagram
    #
    # @param svg_url [String] URL to the light (or only) SVG file
    # @param dark_url [String, nil] when set (auto mode), second link + CSS toggle for prefers-color-scheme
    # @return [String] HTML figure element
    def build_figure_html(svg_url, dark_url: nil)
      if dark_url
        return <<~HTML
          <figure class="#{FIGURE_CLASS}">
          <style>
          .#{LIGHT_CLASS} { display: inline; }
          .#{DARK_CLASS} { display: none; }
          @media (prefers-color-scheme: dark) {
            .#{LIGHT_CLASS} { display: none; }
            .#{DARK_CLASS} { display: inline; }
          }
          </style>
          <a class="#{LIGHT_CLASS}" href="#{svg_url}"><img src="#{svg_url}" alt="Mermaid Diagram"></a>
          <a class="#{DARK_CLASS}" href="#{dark_url}"><img src="#{dark_url}" alt="Mermaid Diagram"></a>
          </figure>
        HTML
      end

      <<~HTML
        <figure class="#{FIGURE_CLASS}">
        <a href="#{svg_url}"><img src="#{svg_url}" alt="Mermaid Diagram"></a>
        </figure>
      HTML
    end

    # Build figure HTML that embeds SVG markup instead of linking to a file.
    #
    # Blank lines inside the figure are removed so Kramdown keeps the SVG in one HTML block.
    # The figure is wrapped in a Liquid raw tag so label text such as `{{ }}` stays literal
    # when Jekyll renders the page. A literal `{% endraw %}` inside the SVG is split so it
    # cannot close that wrapper.
    #
    # @param svg_markup [String] light or only SVG document
    # @param dark_svg_markup [String, nil] dark SVG document when prefers-color-scheme is auto
    # @return [String] HTML figure element
    def build_inline_figure_html(svg_markup, dark_svg_markup: nil)
      light = without_blank_lines(svg_markup)
      figure = if dark_svg_markup
                 dark = without_blank_lines(dark_svg_markup)
                 <<~HTML
                   <figure class="#{FIGURE_CLASS}">
                   <style>
                   .#{LIGHT_CLASS} { display: block; }
                   .#{DARK_CLASS} { display: none; }
                   @media (prefers-color-scheme: dark) {
                     .#{LIGHT_CLASS} { display: none; }
                     .#{DARK_CLASS} { display: block; }
                   }
                   </style>
                   <div class="#{LIGHT_CLASS}">#{light}</div>
                   <div class="#{DARK_CLASS}">#{dark}</div>
                   </figure>
                 HTML
               else
                 <<~HTML
                   <figure class="#{FIGURE_CLASS}">
                   #{light}
                   </figure>
                 HTML
               end
      shield_from_liquid(figure)
    end

    private

    # @return [Hash{String => String}, nil]
    def generate_one(mermaid_source, stem, theme:)
      cache_path = File.join(@config.cache_dir, "#{stem}.svg")
      return { stem => cache_path } if File.exist?(cache_path)

      FileUtils.mkdir_p(@config.cache_dir)
      svg_id = svg_id_for(stem)
      return nil unless MmdcWrapper.render(mermaid_source, cache_path, theme: theme, svg_id: svg_id)

      bg = theme == :dark ? @config.chart_background_dark : @config.chart_background_light
      post_process_svg(cache_path, root_background: bg, svg_id: svg_id)
      { stem => cache_path }
    end

    # @return [Hash{String => String}, nil]
    def generate_auto(mermaid_source, cache_key)
      light_stem = cache_key
      dark_stem = "#{cache_key}-dark"
      light_path = File.join(@config.cache_dir, "#{light_stem}.svg")
      dark_path = File.join(@config.cache_dir, "#{dark_stem}.svg")

      FileUtils.mkdir_p(@config.cache_dir)

      unless File.exist?(light_path)
        light_id = svg_id_for(light_stem)
        return nil unless MmdcWrapper.render(mermaid_source, light_path, theme: :default, svg_id: light_id)

        post_process_svg(light_path, root_background: @config.chart_background_light, svg_id: light_id)
      end

      unless File.exist?(dark_path)
        dark_id = svg_id_for(dark_stem)
        return nil unless MmdcWrapper.render(mermaid_source, dark_path, theme: :dark, svg_id: dark_id)

        post_process_svg(dark_path, root_background: @config.chart_background_dark, svg_id: dark_id)
      end

      { light_stem => light_path, dark_stem => dark_path }
    end

    def post_process_svg(cache_path, root_background:, svg_id:)
      raw = File.read(cache_path)
      svg = raw

      svg = SvgPostProcessor.ensure_text_centering(svg, svg_id: svg_id) if @config.text_centering
      svg = SvgPostProcessor.ensure_foreignobject_overflow(svg, svg_id: svg_id) if @config.overflow_protection
      svg = SvgPostProcessor.apply_root_svg_background(svg, root_background)

      svg = SvgPostProcessor.apply(svg, padding: @config.edge_label_padding)

      File.write(cache_path, svg) unless svg.eql?(raw)
    end

    def svg_id_for(stem)
      "#{SVG_ID_PREFIX}-#{stem}"
    end

    def without_blank_lines(markup)
      markup.gsub(/\n\s*\n/, "\n")
    end

    # @param html [String] inline figure markup
    # @return [String] figure wrapped so a later Liquid render leaves SVG text literal
    def shield_from_liquid(html)
      literal_endraw = "{% endraw %}"
      raw_open = "{% raw %}"
      # `{%` inside `{{ }}` is still a tag, so emit the closer as `{%` plus the remaining text.
      split = "#{literal_endraw}{{ '{%' }} endraw %}#{raw_open}"
      "#{raw_open}#{html.gsub(literal_endraw, split)}#{literal_endraw}"
    end
  end
end
