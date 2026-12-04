# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'yaml'

module TwitterCldr
  module Resources

    class LocaleCanonicalizationTestsImporter < Importer

      requirement :cldr, Versions.cldr_version
      ruby_engine :mri

      private

      def execute
        input_path = File.join(requirements[:cldr].common_path, "testData", "localeIdentifiers", "localeCanonicalization.txt")
        output_file = File.join(TwitterCldr::SPEC_DIR, "shared", "locale_canonicalization_tests.yml")

        lines = File
          .read(input_path)
          .split("\n")
          .reject { |line| line.start_with?("#") }
          .reject(&:empty?)

        tests = lines.map do |line|
          input, expected_output = line.split(";").map(&:strip)

          {
            input: input,
            expected_output: expected_output,
          }
        end

        File.write(output_file, ::YAML.dump(tests))
      end

      def output_path
        params.fetch(:output_path)
      end

    end
  end
end
