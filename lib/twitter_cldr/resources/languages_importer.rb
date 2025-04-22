# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'yaml'
require 'parallel'

module TwitterCldr
  module Resources

    class LanguagesImporter < Importer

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
          LanguageData.new(ancestor_locale, requirements[:cldr]).to_h
        end

        output_file = File.join(output_path, locale.to_s, 'languages.yml')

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


    class LanguageData

      attr_reader :locale, :cldr_req

      def initialize(locale, cldr_req)
        @locale = locale
        @cldr_req = cldr_req
      end

      def to_h
        {
          languages: docset.xpath('//ldml/localeDisplayNames/languages/language').each_with_object({}) do |node, memo|
            next if cldr_req.draft?(node)

            lang_code = node.attribute('type').value.gsub('_', '-').to_sym
            memo[lang_code] ||= {}

            if cldr_req.alt?(node)
              memo[lang_code][cldr_req.alt(node)] = node.content
            else
              memo[lang_code][:default] = node.content
            end
          end
        }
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
