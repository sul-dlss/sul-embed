# frozen_string_literal: true

require 'rails_helper'

RSpec.describe CompanionWindows::ContentListComponent, type: :component do
  let(:viewer) do
    instance_double(Embed::Viewer::DocumentViewer, selected_file_url: 'https://stacks.stanford.edu/file/bc123df4567/issue-1.pdf',
                                                   content_list_formats: ['application/pdf'])
  end

  before do
    render_inline(described_class.new(viewer:))
  end

  it 'draws the list from the IIIF manifest, opening on the selected file' do
    list = page.find('ul#content-list[data-controller="content-list"]')
    expect(list['data-action']).to eq 'iiif-manifest-received@window->content-list#draw'
    expect(list['data-content-list-selected-file-url-value']).to eq 'https://stacks.stanford.edu/file/bc123df4567/issue-1.pdf'
    expect(JSON.parse(list['data-content-list-formats-value'])).to eq ['application/pdf']
  end
end
