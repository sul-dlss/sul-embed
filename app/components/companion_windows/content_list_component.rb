# frozen_string_literal: true

module CompanionWindows
  # The list of files in the companion window. content_list_controller.js draws its entries
  # from the IIIF manifest.
  class ContentListComponent < ViewComponent::Base
    # @param [#selected_file_url, #content_list_formats] viewer
    def initialize(viewer:)
      @viewer = viewer
    end

    attr_reader :viewer
  end
end
