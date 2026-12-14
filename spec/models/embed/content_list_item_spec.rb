# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Embed::ContentListItem do
  subject(:json) { described_class.new(file:, file_uri: 'https://example.com/file', thumbnail_url: nil, selected: false).as_json }

  context 'with a Stanford only audio file' do
    let(:file) { build(:media_file, :audio, :stanford_only) }

    it 'describes it for the content list' do
      expect(json).to include(fileLabel: 'First Audio', defaultIcon: 'audio-thumbnail-icon',
                              isStanfordOnly: true, isLocationRestricted: false)
    end
  end

  context 'with a location restricted video' do
    let(:file) { build(:media_file, :video, :view_location_restricted) }

    it 'describes it for the content list' do
      expect(json).to include(defaultIcon: 'video-thumbnail-icon', isStanfordOnly: false, isLocationRestricted: true)
    end
  end

  context 'with a PDF' do
    let(:file) { build(:media_file, :pdf, :world_downloadable) }

    it 'uses the PDF icon' do
      expect(json).to include(defaultIcon: 'pdf-thumbnail-icon')
    end
  end

  context 'with a file that has no label' do
    let(:file) { build(:resource_file, :document, label: nil, filename: 'issue-1.pdf') }

    it 'uses the filename' do
      expect(json).to include(fileLabel: 'issue-1.pdf')
    end
  end
end
