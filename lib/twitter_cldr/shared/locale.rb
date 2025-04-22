# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'twitter_cldr/shared/likely_subtags'

module TwitterCldr
  module Shared
    class Locale

      include Comparable

      attr_accessor :language, :script, :region, :variants

      class << self
        def parse(locale_or_text)
          LocaleParser.parse(locale_or_text)
        end

        def valid?(locale_text)
          LocaleParser.valid?(locale_text)
        end

        def parse_likely(locale_text)
          LocaleParser.parse_likely(locale_text)
        end

        def split(locale_text)
          LocaleParser.split(locale_text)
        end
      end

      def initialize(language, script = nil, region = nil, variants = [])
        @language = language ? language.to_s : nil
        @script = script ? script.to_s : nil
        @region = region ? region.to_s : nil
        @variants = Array(variants)
      end

      def full_script
        # fall back to abbreviated script if long alias can't be found
        @full_script ||= PropertyValueAliases.long_alias_for('sc', script) || script
      end

      def abbreviated_script
        @short_script ||= PropertyValueAliases.abbreviated_alias_for('sc', script) || script
      end

      def maximize
        LikelySubtags.locale_for(to_s)
      end

      def max_supported
        @max_supported ||= maximize.supported
      end

      def supported(allow_ancestors: true)
        @supported ||= ancestor_chain.sort.find do |loc|
          next if loc.language != language && !allow_ancestors

          TwitterCldr.supported_locales.include?(loc.dasherized.to_sym)
        end
      end

      def dasherized
        join('-')
      end

      def join(delimiter = '_')
        to_a.join(delimiter)
      end

      alias :underscored :join
      alias :to_s :join

      def to_a
        ([language, script, region] + variants).compact
      end

      def permutations(delimiter = '_')
        perms = [
          [language, script, region, *variants].compact.join(delimiter),
          [language, script, region].compact.join(delimiter),
          [language, script].compact.join(delimiter),
          [language, region].compact.join(delimiter),
          language,
        ]

        perms.uniq
      end

      def ==(other)
        language == other.language &&
          script == other.script &&
          region == other.region &&
          variants == other.variants
      end

      alias eql? ==

      def hash
        to_a.hash
      end

      def sort_key
        k = 0
        k += 3 if language
        k += 2 if script
        k += 1 if region
        k
      end

      def <=>(other)
        other.sort_key <=> sort_key
      end

      def ancestor_chain
        ancestry = [self]
        remaining = [self]

        until remaining.empty?
          locale = remaining.pop

          if parent = parent_locales[locale.to_s]
            parent = self.class.parse(parent)
            ancestry << parent
            remaining << parent
          else
            parents = locale.permutations.map { |p| self.class.parse(p) }
            remaining += parents - ancestry
            ancestry += parents - ancestry
          end
        end

        ancestry
      end

      def parent_locales
        @@parent_locales ||= TwitterCldr.get_resource('shared', 'parent_locales')
      end

      def display_name(in_locale: TwitterCldr.locale, **options)
        TwitterCldr::Shared::LocaleDisplayNameFormatter.for(in_locale).format(self, **options)
      end

    end
  end
end
