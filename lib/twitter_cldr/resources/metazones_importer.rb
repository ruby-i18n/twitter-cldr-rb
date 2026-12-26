# encoding: UTF-8

# Copyright 2012 Twitter, Inc
# http://www.apache.org/licenses/LICENSE-2.0

require 'nokogiri'

module TwitterCldr
  module Resources

    class MetazonesImporter < Importer

      requirement :cldr, Versions.cldr_version
      output_path 'shared'
      ruby_engine :mri

      private

      def execute
        output_file = File.join(output_path, 'metazones.yml')
        File.write(output_file, YAML.dump(metazones))
      end

      def metazones
        {
          timezones: timezones,
          primaryzones: primaryzones,
          mapzones: mapzones,
        }
      end

      def timezones
        doc.xpath('//metaZones/metazoneInfo/timezone').each_with_object({}) do |node, memo|
          timezone = node.attr('type').to_sym
          memo[timezone] = metazone(node.xpath('usesMetazone'))
          memo[timezone].sort_by! do |zone|
            [zone[:from] || DateTime.new, zone[:to] || DateTime.now]
          end

          memo[timezone].each do |zone|
            zone[:to] = zone[:to]&.to_s if zone[:to]
            zone[:from] = zone[:from]&.to_s if zone[:from]
          end
        end
      end

      def primaryzones
        doc.xpath('//primaryZones/primaryZone').each_with_object({}) do |node, memo|
          territory = node.attr('iso3166').to_sym
          memo[territory] = node.content
        end
      end

      def mapzones
        doc.xpath('//mapTimezones/mapZone').map do |node|
          {
            type: node.attr('type'),
            territory: node.attr('territory'),
            other: node.attr('other')
          }
        end
      end

      def metazone(nodes)
        nodes.map do |node|
          mzone = node.attr('mzone')
          from = node.attr('from')
          to = node.attr('to')
          utc_offset = node.attr('stdOffset')
          dst_offset = node.attr('dstOffset')

          { metazone: mzone }.tap do |data|
            data[:from] = parse_date(from) if from
            data[:to] = parse_date(to) if to

            data[:utc_offset] = utc_offset.to_i * 60 * 60 if utc_offset
            data[:dst_offset] = dst_offset.to_i * 60 * 60 if dst_offset
          end
        end
      end

      def parse_date(date)
        DateTime.parse(date + ' UTC')
      end

      def output_path
        params.fetch(:output_path)
      end

      def doc
        @doc ||= Nokogiri.XML(
          File.read(
            File.join(
              requirements[:cldr].common_path,
              'supplemental',
              'metaZones.xml'
            )
          )
        )
      end

    end

  end
end
