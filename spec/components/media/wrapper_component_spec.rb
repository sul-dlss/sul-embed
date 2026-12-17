# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Media::WrapperComponent, type: :component do
  subject(:render) do
    render_inline(described_class.new(slot:)) { 'content' }
  end

  let(:slot) { build(:slot, file:, type: 'audio', index:, size:, selected:) }
  let(:file) { build(:media_file, :audio, :world_downloadable) }
  let(:index) { 0 }
  let(:size) { 10 }
  let(:selected) { true }

  before do
    render
  end

  describe 'previous and next buttons' do
    it 'disables previous on the first item' do
      expect(page).to have_css('button[aria-label="Previous item"][disabled]')
      expect(page).to have_css('button[aria-label="Next item"]')
      expect(page).to have_no_css('button[aria-label="Next item"][disabled]')
    end

    context 'when there is only one item' do
      let(:size) { 1 }

      it 'has both buttons disabled' do
        expect(page).to have_css('button[aria-label="Previous item"][disabled]')
        expect(page).to have_css('button[aria-label="Next item"][disabled]')
      end
    end
  end

  describe 'the resource the viewer opens on' do
    it 'is identified by its file, so the content list can show it' do
      expect(page).to have_css('[data-media-wrapper-file-uri-value="https://stacks.stanford.edu/file/bc123df4567/abc_123.mp4"]')
    end

    it 'is visible' do
      expect(page).to have_no_css('[data-controller="media-wrapper"][hidden]', visible: :all)
    end

    context 'when another resource was selected' do
      let(:selected) { false }
      let(:index) { 2 }

      it 'is hidden' do
        expect(page).to have_css('[data-controller="media-wrapper"][hidden]', visible: :all)
      end
    end
  end
end
