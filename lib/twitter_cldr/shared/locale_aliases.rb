# frozen_string_literal: true

module TwitterCldr
  module Shared
    module LocaleAliases
      class << self
        include Enumerable

        def each(&block)
          aliases.each(&block)
        end

        private

        def aliases
          @aliases ||= all_aliases
            .select { |source, _| source.valid? }
            .sort do |(a, _), (b, _)|
              compare_aliases(a, b)
            end
        end

        def compare_aliases(a, b)
          compare_by_total_field_count(a, b) ||
            compare_by_non_empty_field_set(a, b) ||
            compare_by_field_value(a, b)
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#preprocessing
        #
        # For each rule, count the number of items in each field value set (L, S, R, V) and sum the four counts. If two
        # rules have differing sums, order the rule with the greater sum before the rule with the smaller sum.
        #
        #   For example:
        #
        #   {V={hepburn,heploc}} is tied with
        #   {L={en}, R={GB}} (because both have 2 total field value items) and both precede
        #   {R={CA}} (which has 1).
        #
        def compare_by_total_field_count(a, b)
          cmp = b.subtags.count <=> a.subtags.count
          cmp == 0 ? nil : cmp
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#preprocessing
        #
        # For rule pairs that are not differentiated by the previous step (#compare_by_total_field_count), consider the
        # value set for each field in the order L, then S, then R, then V. If one rule has a non-empty value set for
        # that field and the other rule does not, then order the rule with the non-empty value set for that field before
        # the other rule and disregard all later fields. Otherwise, consider the next field.
        #
        #   For example:
        #
        #   {L={zh}, S={Hant}, R={CN}} is tied with
        #   {L={en}, S={Latn}, R={GB}} (because both have non-empty sets for L, S, and R but not for V), and both precede
        #   {L={zh}, S={Hans}, V={pinyin}} (because it lacks values for R), which precedes
        #   {L={en}, R={GB}, V={scouse}} (because it lacks values for S), which precedes
        #   {V={fonipa,hepburn,heploc}} (because it lacks values for L), which is tied with
        #   {V={hepburn,heploc,simple}} (because both have non-empty sets for V but not for L, S, or R).
        #
        def compare_by_non_empty_field_set(a, b)
          a_sets = [a.languages, a.scripts, a.regions, a.variants]
          b_sets = [b.languages, b.scripts, b.regions, b.variants]

          a_sets.each_with_index do |a_set, idx|
            b_set = b_sets[idx]

            if a_set.empty? && !b_set.empty?
              return 1
            elsif !a_set.empty? && b_set.empty?
              return -1
            end
          end

          nil
        end

        # https://www.unicode.org/reports/tr35/tr35-79/tr35.html#preprocessing
        #
        # For rule pairs that are not differentiated by the previous step (#compare_by_non_empty_field_set), consider
        # the value set for each field in the order L, then S, then R, then V as a sequence of subtags. If those lists
        # for the same field of two rules differ, then consider the first position of difference in the two lists and
        # order the rules by code-point order of the field value at that position and disregard all later fields.
        # Otherwise, consider the next field.
        #
        #   For example:
        #
        #   {L={ja}, V={hepburn, heploc}} precedes
        #   {L={zh}, V={1996, pinyin}} (because it has a different field value set for L and "ja" precedes "zh" at the
        #     first position of difference), which precedes
        #   {L={zh}, V={hepburn, heploc}} (because it has the same field value set for L and a different field value set
        #     for V in which "1996" precedes "hepburn" at the first position of difference), which precedes
        #   {L={zh}, V={hepburn, simple}} (because it has the same field value set for L and a different field value set
        #     for V in which "heploc" precedes "simple" at the first position of difference).
        #
        def compare_by_field_value(a, b)
          a_sets = [a.languages, a.scripts, a.regions, a.variants]
          b_sets = [b.languages, b.scripts, b.regions, b.variants]
          a_sets <=> b_sets
        end

        def all_aliases
          @all_aliases ||= [*language_aliases, *script_aliases, *region_aliases]
        end

        def language_aliases
          aliases_for_identity(:language) do |type, repl, reason|
            [
              LocaleAlias.new(LocaleParser.identify_subtags(type), :language, reason),
              LocaleAlias.new(LocaleParser.identify_subtags(repl), :language, reason),
            ]
          end
        end

        def script_aliases
          aliases_for_identity(:script) do |type, repl, reason|
            [
              LocaleAlias.new([[type, [:script]]], :script, reason),
              LocaleAlias.new([[repl, [:script]]], :script, reason)
            ]
          end
        end

        def region_aliases
          aliases_for_identity(:territory) do |type, repl, reason|
            [
              LocaleAlias.new([[type.to_s, [:region]]], :region, reason),
              LocaleAlias.new(Array(repl).map { |region| [region, [:region]] }, :region, reason),
            ]
          end
        end

        def aliases_for_identity(identity)
          aliases_resource[identity].flat_map do |reason, aliases|
            aliases.filter_map do |type, repl|
              yield type.to_s, repl, reason
            end
          end
        end

        def aliases_resource
          @aliases_resource ||=
            TwitterCldr.get_resource('shared', 'aliases')[:aliases]
        end
      end
    end
  end
end
