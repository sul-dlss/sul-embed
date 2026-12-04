# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Media::TagComponent, type: :component do
  subject(:render) do
    render_inline(
      described_class.new(
        resource:, resource_iteration:, druid:, selected_index:, opening_player_options:
      )
    )
  end

  let(:resource_iteration) { instance_double(ActionView::PartialIteration, index: 0, size: 1) }
  let(:druid) { 'bc123df4567' }
  let(:selected_index) { 0 }
  let(:opening_player_options) { {} }

  before do
    render
  end

  context 'with a location restricted video' do
    let(:resource) { build(:resource, :video, files: [build(:media_file, :video, :location_restricted)]) }

    it 'includes the file label as a data attribute' do
      expect(page).to have_css('[data-file-label="First Video"]')
    end

    it 'renders the media player' do
      expect(page).to have_css('[data-controller="media-player"] hlsjs-video', visible: :all)
    end
  end

  context 'with options for the opening player' do
    let(:resource) { build(:resource, :video) }
    let(:opening_player_options) { { start_time: 90.0 } }

    it 'applies them when it is the resource the viewer opens on' do
      expect(page).to have_css('[data-media-player-start-value="90.0"]', visible: :all)
    end

    context 'when the viewer opens on another resource' do
      let(:selected_index) { 1 }

      it 'does not apply them' do
        expect(page).to have_css('[data-controller="media-player"]', visible: :all)
        expect(page).to have_no_css('[data-media-player-start-value]', visible: :all)
      end
    end
  end

  context 'with a world access video' do
    let(:resource_iteration) { instance_double(ActionView::PartialIteration, index: 3, size: 3) }
    let(:resource) { build(:resource, :video, files: [build(:media_file, :video, :world_downloadable)]) }

    it 'does not show any location restricted messages' do
      expect(page).to have_no_css('.sul-embed-media-access-restricted .line1', text: 'Restricted media cannot be played in your location')
    end
  end

  context 'with thumbnails' do
    context 'with an audio resource' do
      let(:resource) { build(:resource, :audio) }

      it 'includes the file level thumbnail data-attribute' do
        object = page.find('[data-media-wrapper-index-value="0"]')
        expect(object['data-thumbnail-url']).to match(%r{%2Faudio_1/square/74,73/})
      end
    end

    context 'with a video resource' do
      let(:resource) { build(:resource, :video) }

      it 'includes the file level thumbnail data-attribute when present' do
        object = page.find('[data-media-wrapper-index-value="0"]')
        expect(object['data-thumbnail-url']).to match(%r{%2Fvideo_1/square/74,73/})
      end
    end

    context 'with a resource that has a jpg, but no jp2' do
      let(:resource) do
        build(:resource, :video, files: [build(:media_file, :video), build(:media_file, :image, mimetype: 'image/jpeg')])
      end

      it 'does not use secondary files like jpgs as thumbnails' do
        object = page.find('[data-media-wrapper-index-value="0"]')

        expect(object['data-thumbnail-url']).to be_blank
      end
    end
  end

  context 'with image files within media objects' do
    let(:resource) do
      build(:resource, :image, files: [build(:media_file, :image)])
    end

    it 'are included as top level objects' do
      expect(page).to have_css('div .osd')
    end
  end

  context 'with PDF files within media objects' do
    let(:resource) { build(:resource, :media_pdf) }

    it 'renders the built in PDF viewer rather than OpenSeadragon' do
      expect(page).to have_css('div .sul-embed-pdf[data-controller="pdf"]')
      expect(page).to have_no_css('div .osd')
    end

    context 'when the resource also has a jp2 thumbnail' do
      let(:resource) do
        build(:resource, :media_pdf, files: [build(:media_file, :pdf, :world_downloadable),
                                             build(:media_file, :image, filename: 'pdf_1.jp2')])
      end

      it 'uses the thumbnail in the content list' do
        object = page.find('[data-media-wrapper-index-value="0"]')
        expect(object['data-thumbnail-url']).to match(%r{%2Fpdf_1/square/74,73/})
      end
    end
  end
end
