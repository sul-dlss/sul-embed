# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Embed::Purl do
  describe 'title' do
    let(:purl) { described_class.new(title: 'File Title') }

    it 'gets the objectLabel from the identityMetadata' do
      expect(purl.title).to eq 'File Title'
    end
  end

  describe 'type' do
    let(:purl) { described_class.new(type: 'file') }

    it 'gets the type attribute from the content metadata' do
      expect(purl.type).to eq 'file'
    end
  end

  describe 'embargoed?' do
    context 'when an item is embargoed' do
      subject(:purl) { described_class.new(embargoed: true) }

      it { is_expected.to be_embargoed }
    end

    context 'when an item is not embargoed' do
      subject(:purl) { described_class.new(embargoed: false) }

      it { is_expected.not_to be_embargoed }
    end
  end

  describe '#purl_url' do
    context 'when item lacks a version id' do
      subject(:purl) { described_class.new(druid: 'kq126jw7402') }

      it 'returns a versionless purl url' do
        expect(purl.purl_url).to eq('https://purl.stanford.edu/kq126jw7402')
      end
    end

    context 'when item has a version id' do
      subject(:purl) { described_class.new(druid: 'kq126jw7402', version_id: 2) }

      it 'returns a versionful purl url' do
        expect(purl.purl_url).to eq('https://purl.stanford.edu/kq126jw7402/version/2')
      end
    end
  end

  describe '#iiif_v3_manifest_url' do
    subject { purl.iiif_v3_manifest_url }

    context 'when item lacks a version id' do
      let(:purl) { described_class.new(druid: 'dz382hy7753') }

      it { is_expected.to eq('https://purl.stanford.edu/dz382hy7753/iiif3/manifest') }
    end

    context 'when item has a version id' do
      let(:purl) { described_class.new(druid: 'dz382hy7753', version_id: 2) }

      it { is_expected.to eq('https://purl.stanford.edu/dz382hy7753/version/2/iiif3/manifest') }
    end
  end

  describe 'embargo_release_date' do
    let(:purl) { described_class.new(embargo_release_date: '2053-12-21') }

    it 'returns the date in the embargo field' do
      expect(purl.embargo_release_date).to match(/\d{4}-\d{2}-\d{2}/)
    end
  end

  describe 'valid?' do
    context 'with empty content metadata' do
      let(:purl) { described_class.new(contents: [], virtual_object: false) }

      it 'is false' do
        expect(purl).not_to be_valid
      end
    end

    context 'with content metadata' do
      let(:purl) { described_class.new(contents: [build(:resource)]) }

      it 'is true' do
        expect(purl).to be_valid
      end
    end
  end

  describe '#resource_files' do
    subject(:resource_files) { purl.resource_files }

    let(:purl) do
      described_class.new(contents: [
                            build(:resource, files: [build(:resource_file, :image), build(:resource_file, :image)]),
                            build(:resource, files: [build(:resource_file, :image), build(:resource_file, :image)])
                          ])
    end

    it 'returns a flattened array of resource files' do
      expect(resource_files).to all(be_a Embed::Purl::ResourceFile)
      expect(resource_files.count).to eq 4
    end
  end

  describe '#size' do
    subject { purl.size }

    let(:purl) do
      described_class.new(contents: [
                            build(:resource, files: [build(:resource_file, :image)]),
                            build(:resource, files: [build(:resource_file, :image)])
                          ])
    end

    it { is_expected.to eq 12_345 * 2 }
  end

  describe '#downloadable_files' do
    subject(:df) { purl.downloadable_files }

    context 'when there are many resources with many files' do
      let(:purl) do
        described_class.new(contents: [
                              build(:resource, files: [build(:resource_file, :world_downloadable), build(:resource_file, :world_downloadable)]),
                              build(:resource, files: [build(:resource_file, :world_downloadable), build(:resource_file, :world_downloadable)])
                            ])
      end

      it 'returns a flattened array of downloadable resource files' do
        expect(df).to all(be_a Embed::Purl::ResourceFile)
        expect(df.count).to eq 4
      end
    end

    context 'when some of the files are no-download' do
      let(:purl) do
        described_class.new(contents: [
                              build(:resource, files: [build(:resource_file, :no_download), build(:resource_file, :world_downloadable)]),
                              build(:resource, files: [build(:resource_file, :no_download), build(:resource_file, :no_download)])
                            ])
      end

      it 'returns only downloadable files (world)' do
        expect(df.count).to eq 1
      end
    end

    context 'when some of the files are stanford only' do
      let(:purl) do
        described_class.new(contents: [
                              build(:resource, files: [build(:resource_file, :no_download), build(:resource_file, :stanford_only)]),
                              build(:resource, files: [build(:resource_file, :stanford_only)])
                            ])
      end

      it 'returns stanford only files' do
        expect(df.count).to eq 2
      end
    end
  end

  describe '#downloadable_transcript_files?' do
    subject(:df) { purl.downloadable_transcript_files? }

    context 'when some of the files are transcripts' do
      let(:purl) do
        described_class.new(contents: [build(:resource, files: [build(:resource_file, :transcript, :world_downloadable), build(:resource_file, :transcript)])])
      end

      it 'returns only the downloadable transcript file' do
        expect(df).to be true
      end
    end
  end

  describe '#hierarchical_contents' do
    let(:root_dir) { Embed::Purl::ResourceDir.new('', [], []) }
    let(:purl) { described_class.new }

    before do
      allow(Embed::HierarchicalContents).to receive(:contents).and_return(root_dir)
    end

    it 'returns root ResourceDir' do
      expect(purl.hierarchical_contents).to be root_dir
      expect(Embed::HierarchicalContents).to have_received(:contents).with(purl.contents)
    end
  end

  describe '#manifest_json_url' do
    subject { purl.manifest_json_url }

    let(:purl) { described_class.new(druid: '12345') }

    it { is_expected.to eq 'https://purl.stanford.edu/12345/iiif3/manifest' }
  end

  describe '#manifest_json_response' do
    subject(:fetch) { purl.manifest_json_response }

    let(:purl) { described_class.new(druid: '12345') }

    it 'returns the manifest body' do
      stub_request(:get, 'https://purl.stanford.edu/12345/iiif3/manifest')
        .to_return(status: 200, body: '{}')

      expect(fetch).to eq '{}'
    end

    it 'raises an error when the response is unsuccessful' do
      stub_request(:get, 'https://purl.stanford.edu/12345/iiif3/manifest').to_return(status: 404)

      expect { fetch }.to raise_error(
        Embed::Purl::ResourceNotAvailable,
        'Resource unavailable https://purl.stanford.edu/12345/iiif3/manifest (status: 404)'
      )
    end

    it 'raises an error when the request times out' do
      stub_request(:get, 'https://purl.stanford.edu/12345/iiif3/manifest').to_timeout

      expect { fetch }.to raise_error(
        Embed::Purl::ResourceNotAvailable,
        'Resource unavailable https://purl.stanford.edu/12345/iiif3/manifest (connection error)'
      )
    end
  end
end
