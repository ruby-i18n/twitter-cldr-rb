# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    # Formats a fraction (0 < number < 1) with a fraction rule set, whose rules are denominators
    # ("100: << сотых"). The rule closest to the fraction is chosen, and its substitutions and
    # plural forms use the numerator: 0.25 is 25 hundredths.
    class FractionRuleSetFormatter < NormalRuleFormatter
      def self.format(fraction, rule_set, rule_group, locale)
        rule = rule_set.rule_for(fraction, true)
        new(rule_set, rule_group, locale).format(fraction, rule)
      end

      # A doubled closing arrow ("<%set<<") keeps the leading zeros: 0.001 is "zero zero one"
      # thousandths, as in ICU's NumeratorSubstitution.
      def left_arrow(number, rule, token)
        numerator = numerator_for(number, rule)
        words = [generate_replacement(numerator, rule, token)]

        if token.length == 3
          loop do
            numerator *= 10
            break if numerator >= rule.base_value

            words.unshift(generate_replacement(0, rule, token))
          end
        end

        words.join(" ")
      end

      def plural(number, rule, token)
        token.render(numerator_for(number, rule))
      end

      def alternation(number, rule, token)
        if numerator_for(number, rule) == 1
          token.right.empty? ? "" : format(number, rule, token.right)
        else
          token.left.empty? ? "" : format(number, rule, token.left)
        end
      end

      private

      def numerator_for(number, rule)
        (number * rule.base_value).round
      end
    end
  end
end
