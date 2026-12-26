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
            ruleset: parse_rbnf_rules((grouping_node / "rbnfRules").first.inner_text),
          }
        end
      end

      def parse_rbnf_rules(text)
        lines = text.split(/\r?\n/)
        groups = []
        cur_group = nil

        lines.each do |line|
          next if line.strip.empty?

          if line.start_with?("%")
            groups << cur_group if cur_group

            cur_group = {
              type: line
                .strip
                .delete_prefix("%")
                .delete_prefix("%")
                .delete_suffix(":"),

              rules: [],
            }

            if line.start_with?("%%")
              cur_group[:access] = "private"
            end
          else
            value_text, rule_text = line.split(":", 2)

            if value_text =~ /\A\d+\/\d+\z/
              value_text, radix_text = value_text.split("/")
            end

            rule = {
              value: cast_value(value_text),
              rule: fix_rule(rule_text)
            }

            if radix_text
              rule[:radix] = cast_value(radix_text)
            end

            cur_group[:rules] << rule
          end
        end

        if cur_group && !cur_group[:rules].empty?
          groups << cur_group
        end

        groups
      end

      def cast_value(val)
        if val =~ /\A[\d]+\z/
          val.to_i
        else
          val
        end
      end

      def fix_rule(rule)
        rule.strip.gsub(/\A'/, '').gsub(/\A‘/, '').gsub("←", '<').gsub("→", '>')
      end

      def doc
        @doc ||= Nokogiri.XML(File.read(input_file))
      end

    end

  end
end
