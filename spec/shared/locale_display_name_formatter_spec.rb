# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'spec_helper'

describe TwitterCldr::Shared::LocaleDisplayNameFormatter do
  describe "#format" do
    it "formats the display name" do
      expect(described_class.for(:en).format("es")).to eq("Spanish")
    end

    it "formats the display name ignoring the region by default" do
      expect(described_class.for(:en).format("es-ES")).to eq("Spanish (Spain)")
    end

    it "formats the display name considering the region when dialect: true is passed" do
      expect(described_class.for(:en).format("es-ES", dialect: true)).to eq("European Spanish")
    end

    it "includes the script" do
      expect(described_class.for(:en).format("sr-Cyrl")).to eq("Serbian (Cyrillic)")
    end

    it "includes the region" do
      expect(described_class.for(:en).format("sr-ME")).to eq("Serbian (Montenegro)")
    end

    it "includes the script first, then region" do
      expect(described_class.for(:en).format("sr-Cyrl-ME")).to eq("Serbian (Cyrillic, Montenegro)")
    end

    it "replaces brackets in the language" do
      expect(described_class.for(:en).format("hi-Latn-IN", dialect: true)).to eq("Hindi [Latin] (India)")
    end

    it "replaces brackets in the script" do
      expect(described_class.for(:fr).format("sr-Cyrs")).to eq("serbe (cyrillique [variante slavonne])")
    end

    it "replaces brackets in the region" do
      expect(described_class.for(:en).format("my-MM")).to eq("Burmese (Myanmar [Burma])")
    end

    it "uses alternative language names when requested" do
      expect(described_class.for(:en).format("az")).to eq("Azerbaijani")
      expect(described_class.for(:en).format("az", language_alt: :short)).to eq("Azeri")
    end

    it "uses alternative script names when requested" do
      expect(described_class.for(:en).format("ar-Arab")).to eq("Arabic (Arabic)")
      expect(described_class.for(:en).format("ar-Arab", script_alt: :variant)).to eq("Arabic (Perso-Arabic)")
    end

    it "uses alternative region names when requested" do
      expect(described_class.for(:en).format("my-MM")).to eq("Burmese (Myanmar [Burma])")
      expect(described_class.for(:en).format("my-MM", region_alt: :short)).to eq("Burmese (Myanmar)")
    end

    it "uses alternative language, script, and region names when requested" do
      result = described_class.for(:en).format("my-Arab-MM")
      alt_result = described_class
        .for(:en)
        .format(
          "my-Arab-MM",
          language_alt: :variant,
          script_alt: :variant,
          region_alt: :short,
        )

      expect(result).to eq("Burmese (Arabic, Myanmar [Burma])")
      expect(alt_result).to eq("Myanmar Language (Perso-Arabic, Myanmar)")
    end

    it "falls back to the language code if the data doesn't contain a name for the language" do
      expect(described_class.for(:en).format("aaa-Cyrl")).to eq("aaa (Cyrillic)")
      expect(described_class.for(:en).format("aaa-Cyrl", dialect: true)).to eq("aaa (Cyrillic)")
    end
  end

  describe "#locale_pattern" do
    it "returns the locale pattern" do
      expect(described_class.for(:en).locale_pattern).to eq("{0} ({1})")
    end
  end

  describe "#locale_separator" do
    it "returns the locale separator pattern" do
      expect(described_class.for(:en).locale_separator).to eq("{0}, {1}")
    end
  end

  describe "#locale_key_type_pattern" do
    it "returns the locale key type pattern" do
      expect(described_class.for(:en).locale_key_type_pattern).to eq("{0}: {1}")
    end
  end

  describe "conformance", slow: true do
    locale_cases = YAML.load_file(File.join(__dir__, "locale_display_name_conformance_tests.yml"))
    locales_to_test = ENV["LOCALES"] ? ENV["LOCALES"].split(",") : nil

    locale_cases.each do |locale, lang_display_cases|
      next unless TwitterCldr.supported_locale?(locale, allow_ancestors: false)
      next if locales_to_test && !locales_to_test.include?(locale.to_s)

      lang_display_cases.each do |lang_display, test_cases|
        test_cases.each do |test_case|
          next if test_case[:source].include?("-t-") || test_case[:source].include?("-u-")

          it "formats #{test_case[:source]} in #{locale}" do
            options = lang_display == :dialect ? { dialect: true } : {}
            got = described_class.for(locale).format(test_case[:source], **options)
            expected = test_case[:expected]

            expect(expected).to(match_normalized(got), <<~MSG)
               Expected: #{test_case[:source]} in #{locale} (#{lang_display}) == #{expected}
                    Got: #{got}
            MSG
          end
        end
      end
    end
  end
end
