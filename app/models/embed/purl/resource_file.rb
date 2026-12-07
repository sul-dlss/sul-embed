# frozen_string_literal: true

module Embed
  class Purl
    class ResourceFile
      NON_DOWNLOADABLE_ROLES = %w[thumbnail].freeze

      def initialize(attributes = {})
        self.attributes = attributes
      end

      def attributes=(hash)
        hash.each do |key, value|
          public_send(:"#{key}=", value)
        end
      end

      # @return [CocinaDisplay::Structural::FileAccess]
      attr_accessor :druid, :label, :filename, :mimetype, :size, :role, :access

      alias title filename

      ##
      # Creates a file url for stacks
      # @param [Boolean] download
      # @return [String]
      def file_url(download: false, version: nil)
        # Allow literal slashes in the file URL (do not encode them)
        encoded_title = title.split('/').map { |title_part| ERB::Util.url_encode(title_part) }.join('/')

        uri = if version
                URI.parse("#{versioned_stacks_url}/version/#{version}/#{encoded_title}")
              else
                URI.parse("#{stacks_url}/#{encoded_title}")
              end
        uri.query = URI.encode_www_form(download: true) if download
        uri.to_s
      end

      # @return [String] the URL for the file in stacks.  We don't add a druid: prefix, so that the file URLs are
      #                  consistent with how the URLs are formed in a IIIF manifest
      def stacks_url
        "#{Settings.stacks_url}/file/#{@druid}"
      end

      def versioned_stacks_url
        "#{Settings.stacks_url}/v2/file/#{@druid}"
      end

      def label_or_filename
        label.presence || filename
      end

      # Can a Stanford user download this file? Thumbnails are never offered for download.
      def downloadable?
        access.downloadable_by?(CocinaDisplay::Viewer.stanford) &&
          NON_DOWNLOADABLE_ROLES.exclude?(role)
      end

      def stanford_only?
        access.view_requirement == :stanford_login
      end

      def world_viewable?
        access.view_requirement == :none
      end

      def no_download?
        access.download_requirement == :unavailable
      end

      def location_restricted?
        access.download_requirement == :location
      end

      def view_location_restricted?
        access.view_requirement == :location
      end

      def world_downloadable?
        access.download_requirement == :none
      end

      def hierarchical_title
        title.split('/').last
      end

      def caption?
        role == 'caption' && !no_download?
      end

      def transcript?
        role == 'transcription'
      end

      def annotations?
        role == 'annotations'
      end

      def georeference_annotations?
        role == 'georeference'
      end

      def pmtiles?
        mimetype == 'application/vnd.pmtiles'
      end

      def pdf?
        mimetype == 'application/pdf'
      end

      def geo_json?
        mimetype == 'application/geo+json'
      end

      def image?
        mimetype =~ %r{image/jp2}i
      end

      def cog?
        mimetype == 'image/tiff; application=geotiff; profile=cloud-optimized'
      end
    end
  end
end
