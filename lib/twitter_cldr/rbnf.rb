# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Rbnf
    autoload :Alternation,                   "twitter_cldr/rbnf/alternation"
    autoload :Formatter,                     "twitter_cldr/rbnf/formatter"
    autoload :FractionRuleSetFormatter,      "twitter_cldr/rbnf/fraction_rule_set_formatter"
    autoload :ImproperFractionRuleFormatter, "twitter_cldr/rbnf/improper_fraction_rule_formatter"
    autoload :MasterRuleFormatter,           "twitter_cldr/rbnf/master_rule_formatter"
    autoload :NegativeRuleFormatter,         "twitter_cldr/rbnf/negative_rule_formatter"
    autoload :NormalRuleFormatter,           "twitter_cldr/rbnf/normal_rule_formatter"
    autoload :ProperFractionRuleFormatter,   "twitter_cldr/rbnf/proper_fraction_rule_formatter"
    autoload :Rule,                          "twitter_cldr/rbnf/rule"
    autoload :RuleFormatter,                 "twitter_cldr/rbnf/rule_formatter"
    autoload :RuleSet,                       "twitter_cldr/rbnf/rule_set"
    autoload :RuleGroup,                     "twitter_cldr/rbnf/rule_group"
    autoload :RuleParser,                    "twitter_cldr/rbnf/rule_parser"
    autoload :Substitution,                  "twitter_cldr/rbnf/substitution"
    autoload :Plural,                        "twitter_cldr/rbnf/plural"

    class PrivateRuleSetError < StandardError; end
    class InvalidRbnfTokenError < StandardError; end
  end
end
