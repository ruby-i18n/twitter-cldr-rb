# frozen_string_literal: true

module TwitterCldr
  module Resources
    class LocaleDisplayNameConformanceTestsImporter < Importer

      requirement :cldr, Versions.cldr_version
      ruby_engine :mri

      private

      def execute
        input_path = File.join(requirements[:cldr].common_path, "testData", "localeIdentifiers", "localeDisplayName.txt")
        output_file = File.join(TwitterCldr::SPEC_DIR, "shared", "locale_display_name_conformance_tests.yml")

        lines = File
          .read(input_path)
          .split(/\r?\n/)
          .map(&:strip)
          .reject { |line| line.empty? || line.start_with?("#") }

        target_locale = nil
        lang_display = nil
        data = {}

        lines.each do |line|
          if line.start_with?("@")
            tag, value = line[1..].split("=")

            case tag
              when "locale"
                target_locale = value
              when "languageDisplay"
                lang_display = value
              else
                raise "Unexpected tag '#{line}'"
            end

            next
          end

          source_locale, expected_display_name = line.split(/;\s+/)

          data[target_locale] ||= {}
          data[target_locale][lang_display] ||= []
          data[target_locale][lang_display] << { source: source_locale, expected: expected_display_name }
        end

        File.open(output_file, 'w:utf-8') do |output|
          output.write(
            ::YAML.dump(TwitterCldr::Utils.deep_symbolize_keys(data))
          )
        end
      end

      def output_path
        params.fetch(:output_path)
      end
    end
  end
end
