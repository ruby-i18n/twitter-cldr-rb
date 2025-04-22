# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'yaml'
require 'parallel'

module TwitterCldr
  module Resources

    class CharactersImporter < Importer

      requirement :cldr, Versions.cldr_version
      output_path 'locales'
      locales TwitterCldr.supported_locales
      ruby_engine :mri

      private

      def execute
        params[:locales].each do |locale|
          import_locale(locale)
        end
      end

      def import_locale(locale)
        data = requirements[:cldr].build_data(locale) do |ancestor_locale|
          CharacterData.new(ancestor_locale, requirements[:cldr]).to_h
        end

        output_file = File.join(output_path, locale.to_s, 'characters.yml')

        File.open(output_file, 'w:utf-8') do |output|
          output.write(
            ::YAML.dump(
              TwitterCldr::Utils.deep_symbolize_keys(locale => data)
            )
          )
        end
      end

      def output_path
        params.fetch(:output_path)
      end

    end


    class CharacterData

      attr_reader :locale, :cldr_req

      def initialize(locale, cldr_req)
        @locale = locale
        @cldr_req = cldr_req
      end

      def to_h
        {
          characters: {
            nested_bracket_replacements: nested_bracket_replacements
          }
        }
      end

      def nested_bracket_replacements
        docset.xpath('//ldml/characters/nestedBracketReplacement').map do |node|
          {
            bracket: node.attribute('bracket').value,
            replacement: node.content,
          }
        end
      end

      def docset
        @docset ||= cldr_req.docset(cldr_main_path, locale)
      end

      def cldr_main_path
        @cldr_main_path ||= File.join(cldr_req.common_path, 'main')
      end

    end

  end
end
