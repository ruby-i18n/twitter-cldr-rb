# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class NegativeRuleFormatter < NormalRuleFormatter
      def right_arrow(number, rule, token)
        generate_replacement(number.abs, rule, token)
      end

      def left_arrow(number, rule, token)
        raise invalid_token_error(token)
      end

      def alternation(number, rule, token)
        raise invalid_token_error(token, "Alternations are not allowed in negative number rules.")
      end

      private

      def invalid_token_error(token, msg = nil)
        InvalidRbnfTokenError.new(msg || "'#{token.value}' not allowed in negative number rules.")
      end
    end
  end
end
