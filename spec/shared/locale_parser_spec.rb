# frozen_string_literal: true

require 'spec_helper'

describe TwitterCldr::Shared::LocaleParser do
  describe '.split' do
    it 'splits by dashes' do
      expect(described_class.split('pt-BR')).to eq(%w[pt BR])
    end

    it 'splits by underscores' do
      expect(described_class.split('pt_BR')).to eq(%w[pt BR])
    end

    it 'splits by spaces' do
      expect(described_class.split('pt BR')).to eq(%w[pt BR])
    end

    it 'splits by a combination of dashes, underscores, and spaces' do
      expect(described_class.split('pt-Latn_BR FOO')).to eq(%w[pt Latn BR FOO])
    end
  end

  describe '.parse' do
    it 'correctly identifies language only' do
      locale = described_class.parse('pt')
      expect(locale.language).to eq('pt')
    end

    it 'correctly identifies full scripts' do
      locale = described_class.parse('und_Hiragana')
      expect(locale.script).to eq('Hiragana')
    end

    it 'correctly identifies abbreviated scripts' do
      locale = described_class.parse('und_Hira')
      expect(locale.script).to eq('Hira')
    end

    it 'correctly identifies language and region' do
      locale = described_class.parse('pt-br')
      expect(locale.language).to eq('pt')
      expect(locale.region).to eq('BR')
    end

    it 'correctly identifies language and script' do
      locale = described_class.parse('pt-latn')
      expect(locale.language).to eq('pt')
      expect(locale.script).to eq('Latn')
    end

    it 'correctly identifies language, script, and region' do
      locale = described_class.parse('pt-latn-br')
      expect(locale.language).to eq('pt')
      expect(locale.script).to eq('Latn')
      expect(locale.region).to eq('BR')
    end

    it 'correctly identifies variants' do
      locale = described_class.parse('pt-fonipa')
      expect(locale.language).to eq('pt')
      expect(locale.variants).to eq(%w[fonipa])
    end

    it 'correctly identifies language, script, region, and variants' do
      locale = described_class.parse('pt-latn-br-fonipa')
      expect(locale.language).to eq('pt')
      expect(locale.script).to eq('Latn')
      expect(locale.region).to eq('BR')
      expect(locale.variants).to eq(%w[fonipa])
    end

    it "sets the region to nil if it can't be identified" do
      locale = described_class.parse('pt-$@')
      expect(locale.language).to eq('pt')
      expect(locale.region).to be_nil
    end

    it "sets the script to nil if it can't be identified" do
      locale = described_class.parse('pt-$@-br')
      expect(locale.language).to eq('pt')
      expect(locale.region).to eq('BR')
      expect(locale.script).to be_nil
    end

    it 'replaces deprecated language subtags' do
      locale = described_class.parse('por')
      expect(locale.language).to eq('pt')
    end

    it 'replaces deprecated region/territory subtags' do
      locale = described_class.parse('pt-bra')
      expect(locale.region).to eq('BR')
    end

    it "raises if the language can't be identified" do
      expect { described_class.parse('$@') }.to raise_error(TwitterCldr::Shared::UnrecognizedSubtagsError)
    end

    it "canonicalizes the legacy AALAND variant" do
      locale = described_class.parse("sv_aaland")
      expect(locale.to_s).to eq("sv_AX")
    end

    it "canonicalizes the legacy BOKMAL variant" do
      locale = described_class.parse("no_bokmal")
      expect(locale.to_s).to eq("nb")
    end

    it "canonicalizes the legacy NYNORSK variant" do
      locale = described_class.parse("no_nynorsk")
      expect(locale.to_s).to eq("nn")
    end

    it "canonicalizes the legacy POLYTONI variant" do
      locale = described_class.parse("und_polytoni")
      expect(locale.to_s).to eq("und_polyton")
    end

    it "canonicalizes the legacy SAAHO variant" do
      locale = described_class.parse("aa_saaho")
      expect(locale.to_s).to eq("ssy")
    end
  end

  describe '.valid?' do
    it 'returns true if the language is valid' do
      expect(described_class.valid?('en')).to eq(true)
    end

    it 'returns false if the language is invalid' do
      expect(described_class.valid?('xz')).to eq(false)
    end
  end

  # see likely_subtags_spec.rb for the complete likely subtags test suite
  describe '.parse_likely' do
    it 'returns a Locale instance' do
      locale = described_class.parse_likely('zh')
      expect(locale).to be_a(TwitterCldr::Shared::Locale)
    end
  end

  describe "canonicalization conformance", slow: true do
    test_cases = YAML.load_file(File.join(__dir__, "locale_canonicalization_tests.yml"))

    test_cases.each do |test_case|
      it "canonicalizes #{test_case[:input]} correctly" do
        locale = TwitterCldr::Shared::Locale.parse(test_case[:input])
        msg = <<~MSG
          Expected: #{test_case[:input]} => #{test_case[:expected_output]}
               Got: #{locale.to_s}
        MSG
        expect(locale.to_s).to(eq(test_case[:expected_output]), msg)
      end
    end
  end
end
