# frozen_string_literal: true

module Media
  class WrapperComponent < ViewComponent::Base
    # @param [Media::Slot] slot the resource this wrapper holds
    def initialize(slot:)
      @slot = slot
    end

    attr_reader :slot

    delegate :file, :file_uri, :index, :size, :selected?, to: :slot

    def call
      tag.div(style: 'flex: 1 0 100%;',
              data: wrapper_data,
              # Only the resource the viewer opens on starts out visible
              hidden: !selected?) do
        tag.div class: 'sul-embed-media-wrapper' do
          content +
            render(Media::PrevNextComponent.new(file:, resource_index: index, size:))
        end
      end
    end

    def wrapper_data
      {
        controller: 'media-wrapper',
        media_wrapper_file_uri_value: file_uri,
        action: 'thumbnail-clicked@window->media-wrapper#toggleVisibility'
      }
    end
  end
end
