# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    class ImproperFractionRuleFormatter < MasterRuleFormatter
      def alternation(number, rule, token)
        if number > 0 && number < 1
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
    end
  end
end
