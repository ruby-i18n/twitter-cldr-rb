# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class ProperFractionRuleFormatter < MasterRuleFormatter
      def open_bracket(number, rule, token)
        raise invalid_token_error(token)
      end

      def close_bracket(number, rule, token)
        raise invalid_token_error(token)
      end

      def alternation(number, rule, token)
        raise invalid_token_error(token, "Alternations are not allowed in proper fraction rules.")
      end

      private

      def invalid_token_error(token, msg = nil)
        InvalidRbnfTokenError.new(msg || "'#{token.value}' not allowed in proper fraction rules.")
      end
    end
  end
end
