# frozen_string_literal: true

class MediaComponent < ViewComponent::Base
  def initialize(viewer:)
    @viewer = viewer
  end

  attr_reader :viewer

  delegate :purl_object, :displayable_resources, :selected_index, :selected_file_url, :page, :start_time,
           :requested_caption, :caption_language, to: :viewer
  delegate :druid, :downloadable_transcript_files?, :downloadable_caption_files?, :downloadable_files, to: :purl_object

  # How to set up the player for the resource the viewer opens on
  def opening_player_options
    { start_time:, caption_filename: requested_caption&.filename }.compact
  end

  # Stimulus values for the controllers on the outer container
  def container_data
    {
      file_auth_selected_file_url_value: selected_file_url,
      transcript_start_value: start_time,
      transcript_language_value: caption_language
    }.compact
  end

  def transcript_message
    return unless downloadable_caption_files?

    return unless downloadable_files.any? { it.caption? && it.stanford_only? }

    'Login to view transcript'
  end
end
