# frozen_string_literal: true

module Embed
  module Viewer
    class Media < CommonViewer
      include Embed::StacksImage

      def component
        MediaComponent
      end

      def importmap
        'media'
      end

      # The resources the viewer draws, in the order they appear in the content list.
      # A resource without a primary file has nothing we know how to display.
      #
      # @return [Array<Embed::Purl::Resource>]
      def displayable_resources
        @displayable_resources ||= purl_object.contents.select { |resource| resource.primary_file.present? }
      end

      # The resource the viewer opens on. Falls back to the first one when no filename was
      # requested, or when the requested one is not a resource we can display.
      #
      # @return [Integer]
      def selected_index
        @selected_index ||= requested_index || 0
      end

      # @return [String, nil] the URL identifying the selected resource in the IIIF manifest
      def selected_file_url
        displayable_resources[selected_index]&.primary_file_url
      end

      # @return [Float] the time in seconds the opening resource should be cued to
      # @return [nil] when the t parameter is not a valid number
      def start_time
        requested = Float(embed_request.t, exception: false)
        requested if requested&.finite? && !requested.negative?
      end

      # @return [Array<Embed::ContentListItem>]
      def content_list_items
        displayable_resources.each_with_index.map do |resource, index|
          ContentListItem.new(file: resource.primary_file, file_uri: resource.primary_file_url,
                              thumbnail_url: content_list_thumbnail_url(resource), selected: index == selected_index)
        end
      end

      # @return [Embed::Purl::MediaFile] the requested caption file
      # @return [nil] if none requested, doesn't exist, or it's not for this resource
      def requested_caption
        return if embed_request.caption_filename.blank?

        captions = displayable_resources[selected_index].caption_files
        captions.find { |file| file.filename == embed_request.caption_filename }
      end

      # @return [String, nil] the language of the requested caption file
      def caption_language
        requested_caption&.language_code
      end

      private

      # An image resource carries no separate thumbnail file; it is its own thumbnail.
      # The 74,73 size accounts for the additional pixel size returned by the image server.
      def content_list_thumbnail_url(resource)
        thumbnail = resource.type == 'image' ? resource.primary_file : resource.thumbnail
        stacks_square_url(purl_object.druid, thumbnail.title, size: '74,73') if thumbnail
      end

      def requested_index
        return if embed_request.filename.blank?

        displayable_resources.index { |resource| resource.primary_file.filename == embed_request.filename }
      end
    end
  end
end
