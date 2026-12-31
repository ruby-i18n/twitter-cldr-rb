# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class RuleGroup
      COMMON_NAME_SEGMENTS = %i(spellout).freeze
      USAGE_SEGMENTS = %i(ordinal cardinal year days numbering financial).freeze
      COUNT_SEGMENTS = %i(singular plural).freeze
      SCRIPT_SEGMENTS = %i(sinokorean native latn).freeze

      attr_reader :rule_sets, :name

      def initialize(rule_sets, name)
        @rule_sets = rule_sets
        @name = name
      end

      def rule_set_for(rule_set_name)
        rule_sets.find do |rule_set|
          rule_set.name == rule_set_name
        end
      end

      def usage_options
        @usage_options ||= rule_set_name_segments & USAGE_SEGMENTS
      end

      def count_options
        @count_options ||= rule_set_name_segments & COUNT_SEGMENTS
      end

      def gender_options
        @gender_options ||= all_genders & rule_set_name_segments
      end

      def case_options
        @case_options ||= all_cases & rule_set_name_segments
      end

      def definiteness_options
        @definiteness_options ||= all_definiteness_options & rule_set_name_segments
      end

      def script_options
        @script_options ||= rule_set_name_segments & SCRIPT_SEGMENTS
      end

      def other_options
        @other_options ||= rule_set_name_segments - [
          *usage_options,
          *count_options,
          *gender_options,
          *case_options,
          *definiteness_options,
          *script_options,
        ]
      end

      private

      def rule_set_name_segments
        @rule_set_name_segments ||= all_rule_set_name_segments - COMMON_NAME_SEGMENTS
      end

      def all_rule_set_name_segments
        @all_rule_set_name_segments ||= rule_sets
          .select(&:public?)
          .flat_map { |rule_set| rule_set.name.split("-") }
          .uniq
          .map { |seg| seg.downcase.to_sym }
      end

      def all_genders
        @@all_genders ||= grammatical_features_resource[:genders].map(&:to_sym)
      end

      def all_cases
        @@all_cases ||= grammatical_features_resource[:cases].map(&:to_sym)
      end

      def all_definiteness_options
        @@all_definiteness_options ||= grammatical_features_resource[:definiteness_options].map(&:to_sym)
      end

      def grammatical_features_resource
        @@grammatical_features_resource ||= TwitterCldr.get_resource(:shared, :grammatical_features)
      end
    end
  end
end
