# encoding: UTF-8

require 'nokogiri'
require 'fileutils'
require 'yaml'

module TwitterCldr
  module Resources

    class GrammaticalFeaturesImporter < Importer

      requirement :cldr, Versions.cldr_version
      output_path 'shared'
      ruby_engine :mri

      private

      def execute
        output_file = File.join(output_path, 'grammatical_features.yml')
        FileUtils.mkdir_p(File.dirname(output_file))

        File.open(output_file, 'w:utf-8') do |output|
          output.write(
            ::YAML.dump(
              TwitterCldr::Utils.deep_symbolize_keys(grammatical_features)
            )
          )
        end
      end

      def grammatical_features
        {
          cases: cases.uniq,
          genders: genders.uniq,
          definiteness_options: definiteness_options.uniq,
        }
      end

      def cases
        doc.xpath("supplementalData/grammaticalData/grammaticalFeatures/grammaticalCase").flat_map do |node|
          node.attribute("values")&.value&.split(" ") || []
        end
      end

      def genders
        doc.xpath("supplementalData/grammaticalData/grammaticalFeatures/grammaticalGender").flat_map do |node|
          node.attribute("values")&.value&.split(" ") || []
        end
      end

      def definiteness_options
        doc.xpath("supplementalData/grammaticalData/grammaticalFeatures/grammaticalDefiniteness").flat_map do |node|
          node.attribute("values")&.value&.split(" ") || []
        end
      end

      def input_file
        @input_file ||= File.join(cldr_supplemental_path, 'grammaticalFeatures.xml')
      end

      def output_path
        params.fetch(:output_path)
      end

      def doc
        @doc ||= Nokogiri.XML(File.read(input_file))
      end

      def cldr_supplemental_path
        @cldr_supplemental_path ||= File.join(requirements[:cldr].common_path, 'supplemental')
      end

    end

  end
end
