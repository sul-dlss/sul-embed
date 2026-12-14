# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Embed::Viewer::Media do
  subject(:media_viewer) { described_class.new(request) }

  let(:request) { Embed::Request.new({ url: 'http://purl.stanford.edu/bc123df4567', filename:, page:, t:, caption_filename: }.compact) }
  let(:filename) { nil }
  let(:page) { nil }
  let(:t) { nil }
  let(:caption_filename) { nil }
  let(:purl) do
    build(:purl, :video, contents: [
            build(:resource, :video),
            build(:resource, :file), # no primary file, so it cannot be displayed
            build(:resource, :image, files: [build(:media_file, :image)]),
            build(:resource, :media_pdf)
          ])
  end

  before do
    allow(Embed::Purl).to receive(:find).and_return(purl)
  end

  describe '#importmap' do
    subject { media_viewer.importmap }

    it { is_expected.to eq 'media' }
  end

  describe '#displayable_resources' do
    it 'omits resources that have no primary file' do
      expect(media_viewer.displayable_resources.map(&:type)).to eq %w[video image file]
    end
  end

  describe '#selected_index' do
    it 'opens on the first resource when no filename was requested' do
      expect(media_viewer.selected_index).to eq 0
    end

    context 'when a filename was requested' do
      let(:filename) { 'program_notes.pdf' }

      it 'opens on that resource, counting only the displayable ones' do
        expect(media_viewer.selected_index).to eq 2
      end
    end

    context 'when the requested filename is not on the object' do
      let(:filename) { 'nope.pdf' }

      it 'falls back to the first resource' do
        expect(media_viewer.selected_index).to eq 0
      end
    end

    context 'when the requested filename belongs to a resource with no primary file' do
      let(:filename) { 'data.zip' }

      it 'falls back to the first resource' do
        expect(media_viewer.selected_index).to eq 0
      end
    end
  end

  describe '#content_list_items' do
    subject(:items) { media_viewer.content_list_items }

    it 'lists the displayable resources, marking the one the viewer opens on' do
      expect(items.map(&:file_uri)).to eq [
        'https://stacks.stanford.edu/file/bc123df4567/abc_123.mp4',
        media_viewer.displayable_resources[1].primary_file_url,
        'https://stacks.stanford.edu/file/bc123df4567/program_notes.pdf'
      ]
      expect(items.map(&:selected)).to eq [true, false, false]
    end

    it 'uses the thumbnail file, an image as its own thumbnail, and no thumbnail when there is none' do
      expect(items[0].thumbnail_url).to match(%r{%2Fvideo_1/square/74,73/})
      expect(items[1].thumbnail_url).to match(%r{%2Fimage_001/square/74,73/})
      expect(items[2].thumbnail_url).to be_nil
    end

    context 'when a video has a jpg, but no jp2' do
      let(:purl) do
        build(:purl, :video, contents: [
                build(:resource, :video, files: [build(:media_file, :video),
                                                 build(:media_file, :image, mimetype: 'image/jpeg')])
              ])
      end

      it 'does not use secondary files like jpgs as thumbnails' do
        expect(items.first.thumbnail_url).to be_nil
      end
    end
  end

  describe '#selected_file_url' do
    it 'identifies the opening resource the way the IIIF manifest does' do
      expect(media_viewer.selected_file_url)
        .to eq 'https://stacks.stanford.edu/file/bc123df4567/abc_123.mp4'
    end

    context 'when a PDF was requested' do
      let(:filename) { 'program_notes.pdf' }

      it 'uses the file URL' do
        expect(media_viewer.selected_file_url)
          .to eq 'https://stacks.stanford.edu/file/bc123df4567/program_notes.pdf'
      end
    end

    context 'when an image was requested' do
      let(:filename) { 'image_001.jp2' }

      it 'uses the image server URL, because that is what the manifest paints' do
        expect(media_viewer.selected_file_url)
          .to eq 'https://stacks.stanford.edu/image/iiif/bc123df4567%2Fimage_001/full/full/0/default.jpg'
      end
    end
  end

  describe '#page' do
    it 'is nil when no page was requested' do
      expect(media_viewer.page).to be_nil
    end

    context 'when a page was requested' do
      let(:page) { '4' }

      it 'is the one-based page number' do
        expect(media_viewer.page).to eq 4
      end
    end

    context 'when the page is not a number' do
      let(:page) { 'invalid' }

      it 'is nil' do
        expect(media_viewer.page).to be_nil
      end
    end
  end

  describe '#start_time' do
    it 'is nil when no start time was requested' do
      expect(media_viewer.start_time).to be_nil
    end

    {
      '90' => 90.0,
      '12.5' => 12.5,
      '0' => 0.0
    }.each do |requested, expected|
      context "when #{requested} was requested" do
        let(:t) { requested }

        it "is #{expected} seconds" do
          expect(media_viewer.start_time).to eq expected
        end
      end
    end

    ['-1', 'abc', '', 'Infinity', 'NaN'].each do |requested|
      context "when #{requested.inspect} was requested" do
        let(:t) { requested }

        it 'is nil' do
          expect(media_viewer.start_time).to be_nil
        end
      end
    end
  end

  describe '#caption_language' do
    it 'is nil when no caption file was requested' do
      expect(media_viewer.caption_language).to be_nil
    end

    context 'when a caption file of the opening resource was requested' do
      let(:caption_filename) { 'abc_123_cap.vtt' }

      it 'is the language of that file' do
        expect(media_viewer.caption_language).to eq 'en'
        expect(media_viewer.requested_caption.filename).to eq 'abc_123_cap.vtt'
      end
    end

    context 'when the caption file is not on the object' do
      let(:caption_filename) { 'nope.vtt' }

      it 'is nil' do
        expect(media_viewer.caption_language).to be_nil
      end
    end

    context 'when the caption file belongs to a resource the viewer does not open on' do
      let(:filename) { 'program_notes.pdf' }
      let(:caption_filename) { 'abc_123_cap.vtt' }

      it 'is nil' do
        expect(media_viewer.caption_language).to be_nil
      end
    end
  end
end
