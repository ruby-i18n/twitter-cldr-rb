# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class NormalRuleFormatter
      attr_reader :rule_set, :rule_group, :omit, :locale

      def initialize(rule_set, rule_group, locale)
        @rule_set = rule_set
        @rule_group = rule_group
        @locale = locale
      end

      def format(number, rule, tokens = rule.tokens)
        tokens.map do |token|
          send(token.type, number, rule, token)
        end.join
      end

      def right_arrow(number, rule, token)
        prev_rule = rule_set.previous_rule_for(rule) if token.length == 3
        remainder = (number.abs % rule.divisor) * (number < 0 ? -1 : 1)
        generate_replacement(remainder, prev_rule, token)
      end

      def left_arrow(number, rule, token)
        quotient = (number.abs / rule.divisor) * (number < 0 ? -1 : 1)
        generate_replacement(quotient, rule, token)
      end

      def equals(number, rule, token)
        generate_replacement(number, rule, token)
      end

      def generate_replacement(number, rule, token)
        if rule_set_name = token.rule_set_reference
          RuleFormatter.format(
            number,
            rule_group.rule_set_for(rule_set_name),
            rule_group,
            locale
          )
        elsif decimal_format = token.decimal_format
          sign = number < 0 ? :negative : :positive
          @data_reader ||= TwitterCldr::DataReaders::NumberDataReader.new(locale)
          decimal_format = @data_reader.pattern_for_sign(decimal_format, sign)
          @decimal_tokenizer ||= TwitterCldr::Tokenizers::NumberTokenizer.new(@data_reader)
          decimal_tokens = @decimal_tokenizer.tokenize(decimal_format)
          @decimal_formatter ||= TwitterCldr::Formatters::NumberFormatter.new(@data_reader)
          @decimal_formatter.format(
            decimal_tokens, number, type: :decimal
          )
        else
          RuleFormatter.format(number, rule_set, rule_group, locale)
        end
      end

      def alternation(number, rule, token)
        if rule.even_multiple_of?(number)
          if !token.right.empty?
            return format(number, rule, token.right)
          end
        else
          if !token.left.empty?
            return format(number, rule, token.left)
          end
        end

        ""
      end

      def plaintext(number, rule, token)
        token.value
      end

      # if a decimal token occurs here, it's actually plaintext
      def decimal(number, rule, token)
        token.value
      end

      def semicolon(number, rule, token)
        ""
      end

      def plural(number, rule, token)
        token.render(number / rule.divisor)
      end

      protected

      def fractional_part(number)
        ".#{number.to_s.split(".")[1] || 0}".to_f
      end

      def integral_part(number)
        number.to_s.split(".").first.to_i
      end

      def transliterate?
        !SKIP_DECIMAL_TRANSLITERATION.include?(locale)
      end
    end
  end
end
