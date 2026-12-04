# frozen_string_literal: true

module TwitterCldr
  module Shared
    class LocaleAlias
      attr_reader :subtags, :type, :reason

      # The reason field is eg. :legacy, etc
      def initialize(subtags, type, reason = :none)
        @subtags = subtags
        @type = type
        @reason = reason
      end

      # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#matches
      #
      # A rule matches a source if and only for all fields, each source field ⊇ type field.
      #
      # Examples:
      #
      # source="ja-heploc-hepburn" and type="und-hepburn"
      #
      # {ja} ⊇ {}	success, und = {}
      # {hepburn, heploc} ⊇ {hepburn}	success
      # so the rule matches the source. (Note that order of variants is immaterial to matching)
      #
      # source="ja-hepburn" and type="und-hepburn-heploc"
      #
      # {ja} ⊇ {}	success, und = {}
      # {hepburn} ⊉ {hepburn, heploc}	failure
      # so the rule does not match the source.
      #
      def matches?(locale)
        # no locale can match an alias with more than one language, since locales can only have a single language
        return false if languages.size > 1

        if languages.size > 0
          return false unless languages.include?(locale.language)
        end

        # no locale can match an alias with more than one script, since locales can only have a single script
        return false if scripts.size > 1

        if scripts.size > 0
          return false unless scripts.include?(locale.script)
        end

        # no locale can match an alias with more than one region, since locales can only have a single region
        return false if regions.size > 1

        if regions.size > 0
          return false unless regions.include?(locale.region)
        end

        if variants.size > 0
          return variants.any? do |variant|
            locale.variants.include?(variant)
          end
        end

        true
      end

      def languages
        @languages ||= subtags_for(:language)
      end

      def scripts
        @scripts ||= subtags_for(:script)
      end

      def regions
        @regions ||= subtags_for(:region)
      end

      def variants
        @variants ||= subtags_for(:variant)
      end

      # Whether or not this alias is a valid locale on its own. This is used to separate alias rules into those used
      # for matching and those that are legacy aliases and therefore skipped.
      def valid?
        # aliases can have multiple languages, etc, but locales cannot
        return false if languages.size > 1
        return false if scripts.size > 1
        return false if regions.size > 1

        subtags.all? do |value, identities|
          !identities.empty?
        end
      end

      def to_s
        @subtags.map(&:first).join("-")
      end

      private

      def subtags_for(identity)
        [].tap do |memo|
          subtags.each do |value, identities|
            memo << value if identities.include?(identity)
          end
        end
      end
    end
  end
end
