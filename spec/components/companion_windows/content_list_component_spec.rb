# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CompanionWindows::ContentListComponent, type: :component do
  let(:viewer) { instance_double(Embed::Viewer::DocumentViewer, content_list_items: [item]) }
  let(:item) do
    Embed::ContentListItem.new(file: build(:resource_file, :document, label: 'Issue 1'),
                               file_uri: 'https://stacks.stanford.edu/file/bc123df4567/issue-1.pdf',
                               thumbnail_url: nil, selected: true)
  end

  before do
    render_inline(described_class.new(viewer:))
  end

  it 'gives the items to the content list controller to draw' do
    list = page.find('ul#content-list[data-controller="content-list"]')
    expect(JSON.parse(list['data-content-list-items-value'])).to eq [
      {
        'fileUri' => 'https://stacks.stanford.edu/file/bc123df4567/issue-1.pdf',
        'fileLabel' => 'Issue 1',
        'thumbnailUrl' => nil,
        'defaultIcon' => 'pdf-thumbnail-icon',
        'isStanfordOnly' => false,
        'isLocationRestricted' => false,
        'isSelected' => true
      }
    ]
  end
end
