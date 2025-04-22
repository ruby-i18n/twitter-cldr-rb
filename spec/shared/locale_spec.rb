# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'spec_helper'

describe TwitterCldr::Shared::Locale do
  context 'with a locale instance (Korean)' do
    let(:locale) { described_class.new('ko', nil, 'KR') }

    describe '#full_script' do
      it 'calculates the long name of the script using Unicode property data' do
        locale = described_class.new('ru_Cyrl_RU').maximize
        expect(locale.script).to eq('Cyrl')
        expect(locale.full_script).to eq('Cyrillic')
      end

      it 'returns the abbreviated name if no long name can be found in property data' do
        max_locale = locale.maximize
        expect(max_locale.script).to eq('Kore')
        expect(max_locale.full_script).to eq('Kore')
      end
    end

    describe '#abbreviated_script' do
      it 'calculates the abbreviated name of the script using Unicode property data' do
        locale = described_class.new('ru_Cyrillic_RU').maximize
        expect(locale.script).to eq('Cyrillic')
        expect(locale.abbreviated_script).to eq('Cyrl')
      end
    end

    # see likely_subtags_spec.rb for the complete likely subtags test suite
    describe '#maximize' do
      it 'returns a Locale instance' do
        expect(locale.maximize).to be_a(described_class)
      end
    end

    describe '#dasherized' do
      it 'adds dashes between the subtags' do
        expect(locale.dasherized).to eq('ko-KR')
      end
    end

    describe '#join' do
      it 'adds a default underscore separator between the subtags' do
        expect(locale.join).to eq('ko_KR')

        # method aliases
        expect(locale.underscored).to eq('ko_KR')
        expect(locale.to_s).to eq('ko_KR')
      end

      it 'adds the given separator between the subtags' do
        expect(locale.join('|')).to eq('ko|KR')
      end
    end

    describe '#to_a' do
      it 'returns an array with all the subtags' do
        expect(locale.to_a).to eq(%w[ko KR])
      end

      it 'includes variants if they are present' do
        locale.variants << 'fonipa'
        expect(locale.to_a).to eq(%w[ko KR fonipa])
      end
    end

    describe '#permutations' do
      it 'generates all combinations of the subtags' do
        expect(locale.permutations).to eq(
          %w(ko_KR ko)
        )
      end

      it 'generates all maximized combinations of the subtags' do
        expect(locale.maximize.permutations).to eq(
          %w(ko_Kore_KR ko_Kore ko_KR ko)
        )
      end
    end

    describe '#ancestor_chain' do
      it 'identifies the correct ancestors' do
        expect(locale.ancestor_chain.map(&:dasherized)).to eq(
          ['ko-KR', 'ko']
        )
      end
    end

    describe '#max_supported' do
      it 'identifies the correct supported locale' do
        expect(locale.max_supported.dasherized).to eq('ko')
      end
    end

    describe "#display_name" do
      it "returns the locale's display name" do
        expect(TwitterCldr::Shared::Locale.parse('es-ES').display_name).to eq("Spanish (Spain)")
      end

      it "accepts the dialect: argument" do
        expect(TwitterCldr::Shared::Locale.parse('es-ES').display_name(dialect: true)).to eq("European Spanish")
      end
    end
  end
end
