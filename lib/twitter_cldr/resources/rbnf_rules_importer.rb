# frozen_string_literal: true

require 'nokogiri'
require 'fileutils'

module TwitterCldr
  module Resources

    class RbnfRulesImporter < Importer

      requirement :cldr, Versions.cldr_version
      output_path './'
      locales TwitterCldr.supported_locales
      ruby_engine :mri

      private

      def execute
        dump_root

        params[:locales].each do |locale|
          dump_locale(locale)
        end
      end

      def dump_root
        rule_set = RbnfRuleSet.new("root", requirements[:cldr])
        output_file = File.join(output_path, 'shared', 'rbnf_root.yml')

        File.open(output_file, 'w:utf-8') do |output|
          output.write(
            ::YAML.dump(
              TwitterCldr::Utils.deep_symbolize_keys(rule_set.to_h),
            )
          )
        end
      end

      def dump_locale(locale)
        cldr_locale = requirements[:cldr].locale_for(locale)

        cldr_locale.ancestors.each do |ancestor_locale|
          next if ancestor_locale == "root"

          rule_set = RbnfRuleSet.new(ancestor_locale, requirements[:cldr])
          next unless File.exist?(rule_set.input_file)

          output_file = File.join(output_path, 'locales', locale.to_s, 'rbnf.yml')
          FileUtils.mkdir_p(File.dirname(output_file))

          File.open(output_file, 'w:utf-8') do |output|
            output.write(
              ::YAML.dump(
                TwitterCldr::Utils.deep_symbolize_keys(locale => rule_set.to_h),
              )
            )
          end

          return
        end
      end

      def output_path
        params.fetch(:output_path)
      end
    end


    class RbnfRuleSet

      attr_reader :locale, :cldr_req

      def initialize(locale, cldr_req)
        @locale = locale
        @cldr_req = cldr_req
      end

      def input_file
        @input_file ||= begin
          locale_fs = locale.to_s.gsub('-', '_')
          File.join(cldr_req.common_path, "rbnf", "#{locale_fs}.xml")
        end
      end

      def to_h
        { rbnf: { grouping: rule_groups } }
      end

      def rule_groups
        doc.xpath("//ldml/rbnf/rulesetGrouping").map do |grouping_node|
          {
            type: grouping_node.attribute("type").value,
            ruleset: (grouping_node / "ruleset").map do |ruleset_node|
              rule_set(ruleset_node)
            end
          }
        end
      end

      def rule_set(ruleset_node)
        attrs = {
          type: ruleset_node.attribute("type").value,
          rules: (ruleset_node / "rbnfrule").map do |rule_node|
            radix = if radix_attr = rule_node.attribute("radix")
              cast_value(radix_attr.value)
            else
              nil
            end

            attrs = {
              value: cast_value(rule_node.attribute("value").value),
              rule: fix_rule(rule_node.text)
            }

            attrs[:radix] = radix if radix
            attrs
          end
        }

        access = ruleset_node.attribute("access")
        attrs[:access] = access.value if access
        attrs
      end

      def cast_value(val)
        if val =~ /\A[\d]+\z/
          val.to_i
        else
          val
        end
      end

      def fix_rule(rule)
        rule.gsub(/\A'/, '').gsub(/\A‘/, '').gsub("←", '<').gsub("→", '>')
      end

      def doc
        @doc ||= Nokogiri.XML(File.read(input_file))
      end

    end

  end
end
