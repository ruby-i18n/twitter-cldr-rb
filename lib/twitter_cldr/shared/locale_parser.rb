# frozen_string_literal: true

module TwitterCldr
  module Shared
    module LocaleParser

      NUMERIC_REGION_REGEX = /\A\d+\z/

      LEGACY_VARIANT_ALIAS_RULES = [
        [
          LocaleAlias.new([["sv", [:language]], ["aaland", [:variant]]], :legacy),
          LocaleAlias.new([["sv", [:language]], ["AX", [:region]]], :legacy),
        ],

        [
          LocaleAlias.new([["no", [:language]], ["bokmal", [:variant]]], :legacy),
          LocaleAlias.new([["nb", [:language]]], :legacy),
        ],

        [
          LocaleAlias.new([["no", [:language]], ["nynorsk", [:variant]]], :legacy),
          LocaleAlias.new([["nn", [:language]]], :legacy),
        ],

        [
          LocaleAlias.new([["polytoni", [:variant]]], :legacy),
          LocaleAlias.new([["polyton", [:variant]]], :legacy),
        ],

        [
          LocaleAlias.new([["aa", [:language]], ["saaho", [:variant]]], :legacy),
          LocaleAlias.new([["ssy", [:language]]], :legacy),
        ],
      ]

      class << self
        # http://unicode.org/reports/tr35/tr35-9.html#Likely_Subtags
        #
        # 1. Make sure the input locale is in canonical form: uses the right
        #    separator, and has the right casing.
        #
        # 2. Replace any deprecated subtags with their canonical values using
        #    the <alias> data in supplemental metadata. Use the first value in
        #    the replacement list, if it exists.
        #
        # 3. If the tag is grandfathered (see <variable id="$grandfathered"
        #    type="choice"> in the supplemental data), then return it.
        #    (NOTE: grandfathered subtags are no longer part of CLDR)
        #
        # 4. Remove the script code 'Zzzz' and the region code 'ZZ' if they
        #    occur; change an empty language subtag to 'und'.
        #
        # 5. Get the components of the cleaned-up tag (language¹, script¹, and
        #    region¹), plus any variants if they exist (including keywords).
        #
        #
        # Alias handling (https://www.unicode.org/reports/tr35/tr35-79/tr35.html#processing-languageids)
        #
        # 1. Canonicalize the syntax of source as per Definition 5.
        #
        # 2. Where the source could be an arbitrary BCP47 language tag, first process as follows:
        #    1. If the source is identical to one of the types in the BCP47 LegacyRules, replace the entire source by
        #       the replacement value.
        #
        #    2. Else if there is an extlang subtag, then apply Step 3 of BCP 47 Section 4.5 to remove the extlang subtag
        #       (possibly adjusting the language subtag). NOTE: extlang subtag detection is not implemented in TwitterCLDR.
        #       1. Don’t apply any of the other canonicalization steps in that section, however.
        #
        #    3. Else if the first subtag is "x", prefix by "und-".
        #
        #    4. Note: there are currently no valid 4-letter primary language subtags. While it is extremely unlikely
        #       that BCP 47 would ever register them, if so then languageAlias mappings will be supplied for them,
        #       mapping to defined CLDR language subtags (from the idStatus="reserved" set).
        #
        # (Continued in .replace_aliased_subtags below)
        #
        def parse(locale_or_text)
          return locale_or_text if locale_or_text.is_a?(self)

          locale_text = locale_or_text.to_s.strip
          locale = normalize(locale_text)

          replace_legacy_variants(locale)
          replace_aliased_subtags(locale)

          locale.language ||= "und"

          locale
        end

        def valid?(locale_text)
          # make sure all subtags have at least one identity, i.e. they exist
          # in one of the language/script/region/variant lists
          identify_subtags(locale_text.strip).all? do |subtag, identities|
            !identities.empty? || subtag.downcase == "und"
          end

          true
        rescue UnrecognizedSubtagsError
          false
        end

        def parse_likely(locale_text)
          LikelySubtags.locale_for(locale_text)
        end

        def split(locale_text)
          locale_text.strip.split(/[-_ ]/)
        end

        def identify_subtags(locale_text)
          candidates = split(locale_text)
          return [] unless candidates[0]

          subtags = []

          case candidates[0].downcase
            when "und", "x"
              candidates.shift
            else
              normalized_language = normalize_subtag(candidates[0], :language)

              if language?(normalized_language)
                subtags << [normalized_language, [:language]]
                candidates.shift
              else
                raise UnrecognizedSubtagsError, "unrecognized language subtag '#{candidates[0]}'"
              end
          end

          candidates.each do |candidate|
            identities = identify_subtag(candidate)
            subtags << [candidate, identities]
          end

          subtags
        end

        private

        def normalize(locale_text)
          Locale.new(nil).tap do |locale|
            subtags = identify_subtags(locale_text)

            until subtags.empty?
              subtag, identities = subtags.shift
              next if identities.empty?

              identities.each do |identity|
                unless subtag_set?(locale, identity)
                  set_subtag(locale, identity, subtag)
                  break
                end
              end
            end
          end
        end

        def subtag_set?(locale, identity)
          case identity
            when :variant
              false
            else
              !!locale.send(identity)
          end
        end

        def set_subtag(locale, identity, subtag)
          case identity
            when :variant
              locale.variants << normalize_subtag(subtag, identity).downcase
              locale.variants.sort!
            else
              locale.send(
                :"#{identity}=", normalize_subtag(subtag, identity)
              )
          end
        end

        def identify_subtag(subtag)
          [].tap do |types|
            # language is handled by #identify_subtags above. It's special in that it can overlap with the other
            # identities; in other words, some languages are also scripts or regions. The special language code "und"
            # should be used to indicate a missing language.
            types << :script   if script?(normalize_subtag(subtag, :script))
            types << :region   if region?(normalize_subtag(subtag, :region))
            types << :variant  if types.empty?
          end
        end

        def language?(subtag)
          languages.include?(subtag)
        end

        def script?(subtag)
          scripts.include?(subtag) ||
            !!PropertyValueAliases.long_alias_for('sc', subtag)
        end

        def region?(subtag)
          regions.include?(subtag) || subtag =~ NUMERIC_REGION_REGEX
        end

        def normalize_subtag(subtag, identity)
          case identity
            when :language, :variant
              subtag.downcase
            when :script
              subtag.capitalize
            when :region
              subtag.upcase
          end
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#legacy-variants
        #
        # Old CLDR specification allowed codes other than registered BCP47 variant subtags used in Unicode language and
        # locale identifiers for representing variations of locale data. Unicode locale identifiers including such
        # variant codes can be converted to the new BCP47 compatible identifiers by following the descriptions below:
        #
        # ┍-----------------------------------------------------------------------------------------------------------┐
        # | Variant code | Description                                                                                |
        # |-----------------------------------------------------------------------------------------------------------|
        # | AALAND       | Åland, variant of "sv" Swedish used in Finland. Use sv_AX to indicate this.                |
        # | BOKMAL       | Bokmål, variant of "no" Norwegian. Use primary language subtag "nb" to indicate this.      |
        # | NYNORSK      | Nynorsk, variant of "no" Norwegian. Use primary language subtag "nn" to indicate this.     |
        # | POSIX        | POSIX variation of locale data. Use Unicode locale extension -u-va-posix to indicate this. |
        # | POLYTONI     | Polytonic, variant of "el" Greek. Use [BCP47] variant subtag polyton to indicate this.     |
        # | SAAHO        | The Saaho variant of Afar. Use primary language subtag "ssy" to indicate this.             |
        # └-----------------------------------------------------------------------------------------------------------┘
        #
        def replace_legacy_variants(source_locale)
          source_locale_str = source_locale.to_s

          legacy_language_aliases.each do |type_alias, repl_alias|
            return parse(repl_alias.to_s) if source_locale_str == type_alias.to_s
          end

          LEGACY_VARIANT_ALIAS_RULES.each do |type_alias, repl_alias|
            if type_alias.matches?(source_locale)
              replace_alias(source_locale, type_alias, repl_alias)
            end
          end
        end

        def legacy_language_aliases
          @legacy_language_aliases ||= LocaleAliases.select do |type_alias, _|
            type_alias.type == :language && type_alias.reason == :legacy
          end
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#processing-languageids
        #
        # To canonicalize a given source:
        #
        # (Continued from .parse above)
        #
        # 3. Find the first matching rule in Alias Rules (from preprocessing)
        #    1. If there are none, return source
        #
        # 4. Transform source according to that rule
        #
        # 5. loop (goto #3)
        #
        def replace_aliased_subtags(source_locale)
          last_type_alias = nil

          loop do
            type_alias, repl_alias = LocaleAliases.find do |type_alias, _|
              type_alias.matches?(source_locale)
            end

            return unless type_alias

            # prevent infinite loop; this should never happen in practice, but just in case...
            return if type_alias == last_type_alias

            last_type_alias = type_alias

            replace_alias(source_locale, type_alias, repl_alias)
          end
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#4-replacement
        #
        # A matching rule can be used to transform the source fields as follows
        #
        # * if type.field ≠ {}
        #   * source.field = (source.field - type.field) ∪ replacement.field
        # * else if source.field = {} and replacement.field ≠ {}
        #   * source.field = replacement.field
        #
        # Example:
        #
        # source="ja-Latn-fonipa-hepburn-heploc"
        #
        # rule =<languageAlias type="und-hepburn-heploc" replacement="und-alalc97">
        #
        # result="ja-Latn-alalc97-fonipa"
        #
        # (note that CLDR canonical order of variants is alphabetical)
        #
        def replace_alias(source_locale, type_alias, repl_alias)
          replace_aliased_language(source_locale, type_alias, repl_alias)
          replace_aliased_script(source_locale, type_alias, repl_alias)
          replace_aliased_region(source_locale, type_alias, repl_alias)
          replace_aliased_variants(source_locale, type_alias, repl_alias)
        end

        def replace_aliased_language(source_locale, type_alias, repl_alias)
          source_locale.language = ((Array(source_locale.language) - type_alias.languages) | repl_alias.languages).first
        end

        def replace_aliased_script(source_locale, type_alias, repl_alias)
          source_locale.script = ((Array(source_locale.script) - type_alias.scripts) | repl_alias.scripts).first
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#territory-exception
        #
        # If the field = territory, and the replacement.field has more than one value, then look up the most likely
        # territory for the base language code (and script, if there is one). If that likely territory is in the list
        # of replacements, use it. Otherwise, use the first territory in the list.
        #
        def replace_aliased_region(source_locale, type_alias, repl_alias)
          if repl_alias.regions.size > 1
            source_locale.region = most_likely_region_for(source_locale, repl_alias.regions)
          else
            source_locale.region = ((Array(source_locale.region) - type_alias.regions) | repl_alias.regions).first
          end
        end

        def replace_aliased_variants(source_locale, type_alias, repl_alias)
          source_locale.variants = (source_locale.variants - type_alias.variants) | repl_alias.variants
          source_locale.variants.sort!
        end

        def most_likely_region_for(locale, regions)
          key = "#{locale.to_s}-#{regions.join("-")}"

          most_likely_region_cache[key] ||= begin
            likely_locale = LikelySubtags.locale_for([locale.language || "und", locale.script].compact.join("-"))

            if likely_locale && regions.include?(likely_locale.region)
              likely_locale.region
            else
              regions.first
            end
          end
        end

        def most_likely_region_cache
          @most_likely_region_cache ||= {}
        end

        def languages
          @languages ||= begin
            langs = validity_resource[:languages].flat_map do |category, langs|
              if category != :reserved
                langs
              end
            end

            langs + languages_from_aliases + ["root"]
          end
        end

        def languages_from_aliases
          @languages_from_aliases ||= begin
            langs = aliases_resource[:language].flat_map do |_, aliases|
              aliases.keys.map do |id|
                id.to_s.split("_").first
              end
            end

            langs.uniq
          end
        end

        def scripts
          @scripts ||= validity_resource[:scripts].values.flatten
        end

        def regions
          @regions ||= validity_resource[:regions].values.flatten + regions_from_aliases
        end

        def regions_from_aliases
          @regions_from_aliases ||= aliases_resource[:territory]
            .flat_map { |_, categories| categories.keys.map(&:to_s) }
            .uniq
        end

        def aliases_resource
          @aliases_resource ||=
            TwitterCldr.get_resource('shared', 'aliases')[:aliases]
        end

        def validity_resource
          @validity_resource ||=
            TwitterCldr.get_resource('shared', 'validity_data')[:validity_data]
        end
      end
    end
  end
end
