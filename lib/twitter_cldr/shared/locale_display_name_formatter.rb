# frozen_string_literal: true

module TwitterCldr
  module Shared
    class LocaleDisplayNameFormatter
      attr_reader :dest_locale

      class << self
        def for(locale)
          cache[locale] ||= new(locale)
        end

        private

        def cache
          @cache ||= {}
        end
      end

      # `format` implements the CLDR Locale Display Name algorithm as
      # defined in the Unicode CLDR specification.
      #
      # @param dialect [Boolean] If true, the region is used when determining the language name. Eg. "European Spanish" when true, "Spanish (Spain)" when false.
      # @param language_alt [Symbol] One of :short, :variant, :menu, :long, :official, or :secondary. Will be used only if available.
      # @param script_alt [Symbol] One of :variant, :stand_alone, :short, or :secondary. Will be used only if available.
      # @param region_alt [Symbol] One of :variant, :short, :chagos, or :biot. Will be used only if available.
      #
      # @see https://www.unicode.org/reports/tr35/tr35-general.html#locale_display_name_algorithm
      def format(locale, dialect: false, language_alt: :default, script_alt: :default, region_alt: :default)
        locale = TwitterCldr::Shared::Locale.parse(locale)
        base_locale_code = base_locale_code_for(locale, dialect, language_alt)
        ldn = dig_with_alt_fallback(languages_resource, base_locale_code&.to_sym, language_alt) || locale.language
        base_locale = TwitterCldr::Shared::Locale.parse(base_locale_code)

        lqs = [
          *script_lqs_for(base_locale, locale, script_alt),
          *region_lqs_for(base_locale, locale, region_alt),
          *variant_lqs_for(base_locale, locale),
          # We do not support t/u extensions at this time
        ]

        if bracket_regexp && bracket_regexp =~ locale_pattern
          ldn.gsub!(bracket_regexp, nested_bracket_replacements)

          lqs.map! do |lq|
            lq.gsub(bracket_regexp, nested_bracket_replacements)
          end
        end

        return ldn if lqs.empty?

        locale_pattern.gsub("{0}", ldn).gsub("{1}", join_lqs(lqs))
      end

      def locale_pattern
        display_pattern_resource[:locale_pattern]
      end

      def locale_separator
        display_pattern_resource[:locale_separator]
      end

      def locale_key_type_pattern
        display_pattern_resource[:locale_key_type_pattern]
      end

      private

      def initialize(dest_locale = TwitterCldr.locale)
        @dest_locale = TwitterCldr.normalize_locale(dest_locale)
      end

      def base_locale_code_for(locale, dialect, language_alt)
        alt_languages = base_languages[language_alt]

        if dialect
          # https://www.unicode.org/reports/tr35/tr35-general.html#Display_Name_Elements
          #
          # 1. Pick the element with the most subtags matching. This is done via Locale#permutations, which starts with
          #    the most specific permutation and iterates to the least specific. We check for matching entries in the
          #    language lists until we find one, which should always be the longest available.
          #
          # 2. If there is more than one such element, pick the one that has subtypes matching earlier. This is done
          #    by sorting on arrays of locale subtags, which causes subtags to be compared in order, i.e. language,
          #    then script, then region, then variants.
          #
          # 3. If there are two such elements, pick the one that is alphabetically less. This is also done by sorting
          #    on arrays of locale subtags. Ruby compares the strings alphabetically at each array position.
          #
          matching_locs = locale
            .permutations("-")
            .select { |loc| alt_languages.include?(loc) || default_base_languages.include?(loc) }
            .map { |loc| TwitterCldr::Shared::Locale.parse(loc) }
            .sort_by do |loc|
              [loc.language || "", loc.script || "", loc.region || "", *loc.variants]
            end

          matching_locs.last&.to_s("-")
        else
          locale.language
        end
      end

      def script_lqs_for(base_locale, locale, script_alt)
        if !base_locale.script && (input_script = locale.script)
          if (script = dig_with_alt_fallback(scripts_resource, input_script.to_sym, script_alt))
            return [script]
          end
        end

        []
      end

      def region_lqs_for(base_locale, locale, region_alt)
        if !base_locale.region && (input_region = locale.region)
          if (territory = dig_with_alt_fallback(territories_resource, input_region.downcase.to_sym, region_alt))
            return [territory]
          end
        end

        []
      end

      def variant_lqs_for(base_locale, locale)
        locale.variants.sort.filter_map do |variant|
          next if base_locale.variants.include?(variant)

          variant_key = variant.upcase.to_sym

          if (variant_name = variants_resource[variant_key])
            variant_name
          elsif (variant_name = types_resource[variant_key])
            variant_name
          else
            variant
          end
        end
      end

      def dig_with_alt_fallback(data, key, alt)
        data.dig(key, alt) || data.dig(key, :default)
      end

      def join_lqs(lqs)
        lqs.inject(nil) do |memo, lq|
          next lq unless memo

          locale_separator.sub("{0}", memo).sub("{1}", lq)
        end
      end

      def display_pattern_resource
        @display_pattern_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :locale_display_patterns)
          .dig(dest_locale, :locale_display_patterns)
      end

      def base_languages
        base_languages_cache[dest_locale] ||= languages_resource.each_with_object({}) do |(locale, alts), memo|
          alts.each_pair do |type, _|
            memo[type] ||= []
            memo[type] << locale.to_s
          end
        end
      end

      def default_base_languages
        base_languages[:default]
      end

      def base_languages_cache
        @@base_languages_cache ||= {}
      end

      def languages_resource
        @languages_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :languages)
          .dig(dest_locale, :languages)
      end

      def territories_resource
        @territories_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :territories)
          .dig(dest_locale, :territories)
      end

      def scripts_resource
        @scripts_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :scripts)
          .dig(dest_locale, :scripts)
      end

      def variants_resource
        @variants_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :variants)
          .dig(dest_locale, :variants)
      end

      def types_resource
        @types_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :types)
          .dig(dest_locale, :types)
      end

      def characters_resource
        @characters_resource ||= TwitterCldr
          .get_locale_resource(dest_locale, :characters)
          .dig(dest_locale, :characters)
      end

      def nested_bracket_replacements
        @nested_bracket_replacements ||= characters_resource[:nested_bracket_replacements].each_with_object({}) do |bracket_data, memo|
          memo[bracket_data[:bracket]] = bracket_data[:replacement]
        end
      end

      def bracket_regexp
        return @bracket_regexp if defined?(@bracket_regexp)

        @bracket_regexp = unless nested_bracket_replacements.empty?
          Regexp.compile(
            nested_bracket_replacements.keys.map { |b| Regexp.escape(b) }.join("|")
          )
        end
      end
    end
  end
end
