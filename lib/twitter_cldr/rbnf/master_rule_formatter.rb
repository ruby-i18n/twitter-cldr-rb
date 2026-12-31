# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class MasterRuleFormatter < NormalRuleFormatter
      # A ">%set>" naming another rule set spells the fractional part as a fraction with that
      # set ("двадцать пять сотых"), which ICU calls a fraction rule set. Otherwise the
      # fractional part is spelled digit by digit, separated by spaces ("two five"), or
      # without them for ">>>" ("〇・〇五"). See ICU's FractionalPartSubstitution:
      # https://github.com/unicode-org/icu/blob/main/icu4j/main/core/src/main/java/com/ibm/icu/text/NFSubstitution.java
      def right_arrow(number, rule, token)
        fraction_rule_set = token.rule_set_reference && rule_group.rule_set_for(token.rule_set_reference)

        if fraction_rule_set && fraction_rule_set != rule_set
          FractionRuleSetFormatter.format(fractional_part(number), fraction_rule_set, rule_group, locale)
        else
          number.to_s.split(".")[1].each_char.map do |digit|
            RuleFormatter.format(digit.to_i, rule_set, rule_group, locale)
          end.join(token.length == 3 ? "" : " ")
        end
      end

      def left_arrow(number, rule, token)
        generate_replacement(integral_part(number), rule, token)
      end

      # The plural form agrees with the integral part ("одна целая", "две целых").
      def plural(number, rule, token)
        token.render(integral_part(number))
      end

      def alternation(number, rule, token)
        default_alternation(number, rule, token)
      end

      protected

      def default_alternation(number, rule, token)
        if number.is_a?(Integer)
          if !token.right.empty?
            format(number, rule, token.right)
          end
        else
          if !token.left.empty?
            format(number, rule, token.left)
          end
        end

        ""
      end
    end
  end
end
