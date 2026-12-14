# frozen_string_literal: true

module Media
  class TagComponent < ViewComponent::Base
    with_collection_parameter :resource
    SUPPORTED_MEDIA_TYPES = %i[audio video].freeze

    # @param [Purl::Resource] resource This resource is expected to have a primary file.
    # @param [#index] resource_iteration Information about what part of the collection we are in
    # @param [String] druid the object identifier
    # @param [Integer] selected_index the offset of the resource the viewer opens on
    # @param [Integer, nil] page the one-based page a PDF should open to
    # @param [Hash] opening_player_options how to set up the player when this is the resource the viewer
    #   opens on (see Media::PlayerComponent)
    def initialize(resource:, resource_iteration:, druid:, selected_index: 0, page: nil, opening_player_options: {})
      @resource = resource
      @file = resource.primary_file
      @resource_iteration = resource_iteration
      @druid = druid
      @selected_index = selected_index
      @page = page
      @opening_player_options = opening_player_options
    end

    attr_reader :file, :druid, :page

    delegate :type, to: :@resource
    delegate :primary_file_url, to: :@resource

    # Whether this is the resource the viewer opens on
    def selected?
      @resource_iteration.index == @selected_index
    end

    def call
      return render player if audio_or_video?
      return render PdfComponent.new(slot:, page:) if file.pdf?

      render PreviewImageComponent.new(druid:, slot:)
    end

    # Only the resource the viewer opens on gets the requested start time and caption language
    def player
      PlayerComponent.new(resource: @resource, druid:, slot:,
                          **(selected? ? @opening_player_options : {}))
    end

    def audio_or_video?
      SUPPORTED_MEDIA_TYPES.include?(type.to_sym)
    end

    def slot
      Slot.new(file:, type:, file_uri: primary_file_url, selected: selected?,
               index: @resource_iteration.index, size: @resource_iteration.size)
    end
  end
end
