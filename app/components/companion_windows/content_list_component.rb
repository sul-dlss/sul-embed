# frozen_string_literal: true

module CompanionWindows
  # The list of files in the companion window. content_list_controller.js draws its entries.
  class ContentListComponent < ViewComponent::Base
    # @param [#content_list_items] viewer
    def initialize(viewer:)
      @viewer = viewer
    end

    attr_reader :viewer
  end
end
