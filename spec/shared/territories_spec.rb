# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'spec_helper'

describe TwitterCldr::Shared::Territories do
  describe "#translate_territory" do
    it "should translate country names from one locale to another" do
      expect(described_class.translate_territory("Russia", :en, :es)).to match_normalized("Rusia")
      expect(described_class.translate_territory("Rusia", :es, :en)).to match_normalized("Russia")
      expect(described_class.translate_territory("Spain", :en, :es)).to match_normalized("España")
      expect(described_class.translate_territory("España", :es, :ru)).to match_normalized("Испания")
    end

    it "should return alternate names when requested" do
      expect(described_class.translate_territory("Côte d’Ivoire", :en, :es)).to match_normalized("Côte d’Ivoire")
      expect(described_class.translate_territory("Côte d’Ivoire", :en, :es, alt: :variant)).to match_normalized("Costa de Marfil")
      expect(described_class.translate_territory("Ivory Coast", :en, :es)).to match_normalized("Côte d’Ivoire")
      expect(described_class.translate_territory("Ivory Coast", :en, :es, alt: :variant)).to match_normalized("Costa de Marfil")
    end

    it "should be capitalization agnostic" do
      expect(described_class.translate_territory("russia", :en, :es)).to match_normalized("Rusia")
      expect(described_class.translate_territory("RUSSIA", :en, :es)).to match_normalized("Rusia")
    end

    it "defaults the destination language to the global locale (en by default)" do
      expect(described_class.translate_territory("Rusia", :es)).to match_normalized("Russia")
      expect(described_class.translate_territory("Россия", :ru)).to match_normalized("Russia")
    end

    it "defaults source and destination language to the global locale (en by default) if not given" do
      expect(described_class.translate_territory("Russia")).to match_normalized("Russia")
      TwitterCldr.locale = :es
      expect(described_class.translate_territory("Russia")).to match_normalized("Rusia")
    end

    it "should return nil if no translation was found" do
      expect(described_class.translate_territory("Russia", :en, :blarg)).to eq(nil)
    end
  end

  describe "#from_territory_code_for_locale" do
    it "should return the territory in the correct locale for the given locale code" do
      expect(described_class.from_territory_code_for_locale(:ES, :en)).to match_normalized("Spain")
      expect(described_class.from_territory_code_for_locale(:GB, :es)).to match_normalized("Reino Unido")
    end

    it "should work with lower-case country codes" do
      expect(described_class.from_territory_code_for_locale(:es, :en)).to match_normalized("Spain")
      expect(described_class.from_territory_code_for_locale(:gb, :es)).to match_normalized("Reino Unido")
    end
  end

  describe "#from_territory_code" do
    it "should return the language in the default locale for the given locale code" do
      expect(described_class.from_territory_code(:ES)).to match_normalized("Spain")
      expect(described_class.from_territory_code(:RU)).to match_normalized("Russia")
      TwitterCldr.locale = :es
      expect(described_class.from_territory_code(:ES)).to match_normalized("España")
    end
  end

  describe "#all_for" do
    it "should return a hash of all languages for the given language code" do
      territories = described_class.all_for(:es)
      expect(territories).to be_a(Hash)
      expect(territories[:ru]).to match_normalized("Rusia")
    end

    it "should return an empty hash for an invalid language" do
      territories = described_class.all_for(:blarg)
      expect(territories).to eq({})
    end
  end

  describe "#all" do
    it "should use the default language to get the language hash" do
      territories = described_class.all
      expect(territories).to be_a(Hash)
      expect(territories[:ru]).to match_normalized("Russia")
      expect(territories[:de]).to match_normalized("Germany")

      TwitterCldr.locale = :es
      territories = described_class.all
      expect(territories).to be_a(Hash)
      expect(territories[:ru]).to match_normalized("Rusia")
      expect(territories[:de]).to match_normalized("Alemania")
    end
  end

  describe "#deep_normalize_territory_code_keys" do
    it 'normalizes correctly' do
      normalized = described_class.deep_normalize_territory_code_keys({
        "is" => [
          { "US" => "United States", 5 => "Suður-Ameríka" },
          { "009" => "Eyjaálfa" }
        ]
      })

      expect(normalized).to eq({ is: [{ "5": "Suður-Ameríka", us: "United States" }, { "009": "Eyjaálfa" }] })
    end
  end
end
