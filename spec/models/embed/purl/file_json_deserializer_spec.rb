# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Embed::Purl::FileJsonDeserializer do
  subject(:file) { described_class.new('bc123df4567', 'Captions', json, 'video').deserialize }

  let(:json) do
    {
      'filename' => 'abc_123_cap.vtt',
      'hasMimeType' => 'text/vtt',
      'size' => 1234,
      'use' => 'caption',
      'languageTag' => 'en',
      'access' => { 'view' => 'world', 'download' => 'world' }
    }.merge(flags)
  end
  let(:flags) { {} }

  context 'when the captions were made by people' do
    let(:flags) { { 'sdrGeneratedText' => false, 'correctedForAccessibility' => false } }

    it 'is neither auto-generated nor corrected' do
      expect(file).not_to be_sdr_generated
      expect(file).not_to be_corrected_for_accessibility
    end
  end

  context 'when the captions were auto-generated and corrected' do
    let(:flags) { { 'sdrGeneratedText' => true, 'correctedForAccessibility' => true } }

    it 'is both' do
      expect(file).to be_sdr_generated
      expect(file).to be_corrected_for_accessibility
    end
  end

  context 'when the cocina does not say' do
    it 'is neither auto-generated nor corrected' do
      expect(file).not_to be_sdr_generated
      expect(file).not_to be_corrected_for_accessibility
    end
  end
end
