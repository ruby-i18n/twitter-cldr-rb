# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class RuleFormatter
      class << self
        attr_accessor :keep_soft_hyphens

        def format(number, rule_set, rule_group, locale)
          rule = rule_set.rule_for(number)
          formatter = formatter_for(rule, rule_set, rule_group, locale)
          result = formatter.format(number, rule)
          keep_soft_hyphens ? result : remove_soft_hyphens(result)
        end

        def formatter_for(rule, rule_set, rule_group, locale)
          const = case rule.base_value
            when Rule::MASTER
              MasterRuleFormatter
            when Rule::IMPROPER_FRACTION, Rule::IMPROPER_FRACTION_ALT
              ImproperFractionRuleFormatter
            when Rule::PROPER_FRACTION, Rule::PROPER_FRACTION_ALT
              ProperFractionRuleFormatter
            when Rule::NEGATIVE
              NegativeRuleFormatter
            else
              NormalRuleFormatter
          end

          const.new(rule_set, rule_group, locale)
        end

        private

        def remove_soft_hyphens(result)
          result.gsub([173].pack("U*"), "")
        end
      end

      self.keep_soft_hyphens = true  # default value
    end
  end
end
