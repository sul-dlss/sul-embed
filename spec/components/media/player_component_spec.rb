# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Media::PlayerComponent, type: :component do
  subject(:render) do
    render_inline(described_class.new(resource:, druid:, slot:, start_time:, caption_filename:))
  end

  let(:slot) { build(:slot, file: resource.primary_file, type: resource.type) }
  let(:druid) { 'bc123df4567' }
  let(:start_time) { nil }
  let(:caption_filename) { nil }

  before do
    render
  end

  context 'with a video' do
    let(:resource) { build(:resource, :video) }

    it 'uses the Video.js v10 custom elements' do
      expect(page).to have_css('video-player video-skin hlsjs-video', visible: :all)
    end

    it 'does not cue the player to a start time' do
      expect(page).to have_no_css('[data-media-player-start-value]', visible: :all)
    end

    context 'with a start time' do
      let(:start_time) { 90.0 }

      it 'cues the player to it' do
        expect(page).to have_css('[data-controller="media-player"][data-media-player-start-value="90.0"]',
                                 visible: :all)
      end
    end
  end

  describe 'with a poster' do
    context 'when a file level thumbnail is present' do
      let(:resource) { build(:resource, :video) }

      it 'includes a poster attribute' do
        expect(page).to have_css('hlsjs-video[poster]', visible: :all)
        video = page.find('hlsjs-video[poster]', visible: :all)
        expect(video['poster']).to match(%r{/bc123df4567%2Fvideo_1/full/})
      end
    end

    context 'when the file-level thumbnail is downloadable' do
      let(:resource) do
        build(:resource, :video,
              files: [
                build(:media_file, :video),
                build(:media_file, :image, :world_downloadable, filename: 'video_1.jp2')
              ])
      end

      it 'uses a large thumbnail' do
        video = page.find('hlsjs-video[poster]', visible: :all)
        expect(video['poster']).to match(%r{/full/!800,600/})
      end
    end

    context 'when a file level thumbnail is not present' do
      let(:resource) do
        build(:resource, :video,
              files: [build(:media_file, :video, :stanford_only)])
      end

      it 'shows the locked icon' do
        video = page.find('hlsjs-video[poster]', visible: :all)
        expect(video['poster']).to match(/locked-media-poster/)
      end
    end
  end

  context 'with audio' do
    let(:resource) { build(:resource, :audio) }

    context 'when a file level thumbnail is not present' do
      let(:resource) do
        build(:resource, :audio, files: [build(:media_file, :audio)])
      end

      it 'includes the default poster attribute' do
        audio = page.find('hlsjs-video[poster]', visible: :all)
        expect(audio['poster']).to match(/waveform-audio-poster/)
      end
    end
  end

  context 'with captions' do
    let(:resource) { build(:resource, :video) }

    it 'has a track element' do
      expect(page).to have_css('track[src="https://stacks.stanford.edu/file/bc123df4567/abc_123_cap.vtt"]')
    end

    it 'configures the media source for authorization' do
      expect(page).to have_css(
        'hlsjs-video[data-media-src="https://stacks.stanford.edu/file/bc123df4567/abc_123.mp4"]',
        visible: :all
      )
    end

    context 'with captions for multiple languages' do
      let(:resource) do
        build(:resource, :video, files: [build(:media_file, :video),
                                         build(:media_file, :caption, language: 'en'),
                                         build(:media_file, :caption, language: 'ru')])
      end

      it 'has track elements with multiple languages' do
        expect(page).to have_css('track[srclang="en"][label="English"]')
        expect(page).to have_css('track[srclang="ru"][label="Russian"]')
      end

      # The transcript panel fetches these itself rather than reading the player's text
      # tracks, which only expose the cues of the language currently on screen.
      # It marks the ones the player shows on load, so the transcript can open on those too.
      it 'lists every caption file for the transcript panel' do
        captions = JSON.parse(page.find('hlsjs-video', visible: :all)['data-captions'])

        expect(captions).to eq [
          { 'language' => 'en', 'label' => 'English',
            'url' => 'https://stacks.stanford.edu/file/bc123df4567/abc_123_cap.vtt', 'default' => true },
          { 'language' => 'ru', 'label' => 'Russian',
            'url' => 'https://stacks.stanford.edu/file/bc123df4567/abc_123_cap.vtt', 'default' => false }
        ]
      end
    end

    context 'with caption with no specified language' do
      let(:resource) do
        build(:resource, :video, files: [build(:media_file, :video),
                                         build(:media_file, :caption)])
      end

      it 'has a track element with code and label for English' do
        expect(page).to have_css('track[srclang="en"][label="English"]')
      end
    end
  end

  describe 'the captions shown when the media loads' do
    let(:resource) do
      build(:resource, :video, files: [
              build(:media_file, :video, :world_downloadable),
              build(:media_file, :caption, :world_downloadable, language: 'de', filename: 'abc_123_ger_cap.vtt'),
              build(:media_file, :caption, :world_downloadable, language: 'en', filename: 'abc_123_eng_cap.vtt')
            ])
    end

    it 'are the first ones when none were requested' do
      expect(page).to have_css('track[default]', count: 1, visible: :all)
      expect(page).to have_css('track[default][srclang="de"]', visible: :all)
    end

    context 'when a caption file was requested' do
      let(:caption_filename) { 'abc_123_eng_cap.vtt' }

      it 'are the ones in that file' do
        expect(page).to have_css('track[default]', count: 1, visible: :all)
        expect(page).to have_css('track[default][srclang="en"]', visible: :all)
      end
    end

    context 'when the requested caption file is not on this resource' do
      let(:caption_filename) { 'nope.vtt' }

      it 'are the first ones' do
        expect(page).to have_css('track[default]', count: 1, visible: :all)
        expect(page).to have_css('track[default][srclang="de"]', visible: :all)
      end
    end

    context 'when the first captions are auto-generated' do
      let(:resource) do
        build(:resource, :video, files: [
                build(:media_file, :video, :world_downloadable),
                build(:media_file, :autogenerated_media_transcript, :world_downloadable, language: 'de',
                                                                                         filename: 'abc_123_ger_cap.vtt'),
                build(:media_file, :caption, :world_downloadable, language: 'en', filename: 'abc_123_eng_cap.vtt')
              ])
      end

      it 'shows the first ones that were not' do
        expect(page).to have_css('track[default]', count: 1, visible: :all)
        expect(page).to have_css('track[default][srclang="en"]', visible: :all)
      end

      it 'tells the transcript panel which ones it shows' do
        captions = JSON.parse(page.find('hlsjs-video', visible: :all)['data-captions'])

        expect(captions.to_h { [it['language'], it['default']] }).to eq('de' => false, 'en' => true)
      end

      context 'when they were requested' do
        let(:caption_filename) { 'abc_123_ger_cap.vtt' }

        it 'shows them anyway' do
          expect(page).to have_css('track[default]', count: 1, visible: :all)
          expect(page).to have_css('track[default][srclang="de"]', visible: :all)
        end
      end
    end

    context 'when all the captions are auto-generated' do
      let(:resource) do
        build(:resource, :video, files: [
                build(:media_file, :video, :world_downloadable),
                build(:media_file, :autogenerated_media_transcript, :world_downloadable, *german_traits,
                      language: 'de', filename: 'abc_123_ger_cap.vtt'),
                build(:media_file, :autogenerated_media_transcript, :world_downloadable, *english_traits,
                      language: 'en', filename: 'abc_123_eng_cap.vtt')
              ])
      end
      let(:german_traits) { [] }
      let(:english_traits) { [] }

      it 'shows none when none were corrected' do
        expect(page).to have_no_css('track[default]', visible: :all)
      end

      context 'when some were corrected' do
        let(:english_traits) { [:corrected_for_accessibility] }

        it 'shows the first ones that were' do
          expect(page).to have_css('track[default]', count: 1, visible: :all)
          expect(page).to have_css('track[default][srclang="en"]', visible: :all)
        end
      end

      context 'when they were all corrected' do
        let(:german_traits) { [:corrected_for_accessibility] }
        let(:english_traits) { [:corrected_for_accessibility] }

        it 'shows the first ones' do
          expect(page).to have_css('track[default]', count: 1, visible: :all)
          expect(page).to have_css('track[default][srclang="de"]', visible: :all)
        end
      end

      context 'when uncorrected ones were requested' do
        let(:caption_filename) { 'abc_123_ger_cap.vtt' }

        it 'shows them anyway' do
          expect(page).to have_css('track[default]', count: 1, visible: :all)
          expect(page).to have_css('track[default][srclang="de"]', visible: :all)
        end
      end
    end

    context 'when there are human and auto-generated captions in the same language' do
      let(:resource) do
        build(:resource, :video, files: [
                build(:media_file, :video, :world_downloadable),
                build(:media_file, :autogenerated_media_transcript, :world_downloadable, filename: 'abc_123_auto_cap.vtt'),
                build(:media_file, :caption, :world_downloadable, filename: 'abc_123_eng_cap.vtt')
              ])
      end

      it 'shows the ones that were not auto-generated when neither was requested' do
        expect(page).to have_css('track[default]', count: 1, visible: :all)
        expect(page).to have_css("track[default][src$='/abc_123_eng_cap.vtt']", visible: :all)
      end

      %w[abc_123_auto_cap.vtt abc_123_eng_cap.vtt].each do |filename|
        context "when #{filename} was requested" do
          let(:caption_filename) { filename }

          it 'shows that file' do
            expect(page).to have_css('track[default]', count: 1, visible: :all)
            expect(page).to have_css("track[default][src$='/#{filename}']", visible: :all)
          end
        end
      end
    end
  end
end
