# frozen_string_literal: true

module Embed
  # One entry in the companion window's content list. The list is drawn in the browser by
  # thumbnail.js, so this serializes to the properties it expects.
  #
  # @param [Embed::Purl::ResourceFile] file the file the entry shows
  # @param [String] file_uri identifies the file in the IIIF manifest
  # @param [String, nil] thumbnail_url the image to show; falls back to an icon for the file type
  # @param [Boolean] selected whether this is the file the viewer opens on
  ContentListItem = Data.define(:file, :file_uri, :thumbnail_url, :selected) do
    def as_json(*)
      {
        fileUri: file_uri,
        fileLabel: file.label_or_filename,
        thumbnailUrl: thumbnail_url,
        defaultIcon: default_icon,
        isStanfordOnly: file.stanford_only?,
        isLocationRestricted: file.view_location_restricted?,
        isSelected: selected
      }
    end

    # The CSS class for the icon shown when there is no thumbnail
    def default_icon
      return 'pdf-thumbnail-icon' if file.pdf?
      return 'audio-thumbnail-icon' if file.mimetype.start_with?('audio/')

      'video-thumbnail-icon'
    end
  end
end
