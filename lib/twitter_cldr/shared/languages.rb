# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

module TwitterCldr
  module Shared
    module Languages

      class << self

        def all
          all_for(TwitterCldr.locale)
        end

        def all_for(code)
          get_resource(code)[:languages].each_with_object({}) do |(code, alts), memo|
            memo[code] = alts[:default]
          end
        rescue
          {}
        end

        def from_code(code, alt: :default)
          from_code_for_locale(code, TwitterCldr.locale, alt: alt)
        end

        def from_code_for_locale(code, locale = TwitterCldr.locale, alt: :default)
          languages = get_resource(locale)[:languages]
          languages.dig(TwitterCldr.normalize_locale(code), alt) ||
            languages.dig(TwitterCldr.normalize_locale(code), :default)
        rescue
          nil
        end

        def translate_language(language, source_locale = :en, dest_locale = TwitterCldr.locale, alt: :default)
          lang_code, _ = get_resource(source_locale)[:languages].find do |_, other_language_names|
            other_language_names.any? do |_, other_language_name|
              other_language_name.downcase == language.downcase
            end
          end

          if lang_code
            get_resource(dest_locale)[:languages].dig(lang_code, alt) ||
              get_resource(dest_locale)[:languages].dig(lang_code, :default)
          end
        rescue
          nil
        end

        def is_rtl?(locale)
          locale = TwitterCldr.normalize_locale(locale)
          TwitterCldr.get_locale_resource(locale, :layout)[locale][:layout][:orientation][:character_order] == "right-to-left"
        end

        protected

        def get_resource(locale)
          locale = TwitterCldr.normalize_locale(locale)
          TwitterCldr.get_locale_resource(locale, :languages)[locale]
        end

      end

    end
  end
end
