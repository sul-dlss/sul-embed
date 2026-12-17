# frozen_string_literal: true

# Stands in for the IIIF v3 manifest a viewer fetches from purl. It is built from the same purl
# object the page was rendered from, and holds only the parts the viewers read: a canvas for each
# resource that has files, its access services and its thumbnail.
module IiifManifestHelper
  include Embed::StacksImage

  IIIF_TYPES = { 'audio' => 'Sound', 'video' => 'Video' }.freeze

  def receive_manifest(purl)
    manifest = { items: purl.contents.filter_map { iiif_canvas(it) } }
    wait_for_content_list
    page.execute_script <<~JAVASCRIPT
      window.dispatchEvent(new CustomEvent("iiif-manifest-received", { detail: #{manifest.to_json} }))
    JAVASCRIPT
  end

  private

  # The manifest event is not replayed, so the content list must be listening before it is sent
  def wait_for_content_list
    page.document.synchronize do
      connected = page.evaluate_script(<<~JAVASCRIPT)
        !!window.Stimulus?.getControllerForElementAndIdentifier(document.getElementById("content-list"), "content-list")
      JAVASCRIPT
      raise Capybara::ExpectationNotMet, 'the content list is not connected' unless connected
    end
  end

  def iiif_canvas(resource)
    file = resource.primary_file || resource.files.first
    return unless file # like purl, which gives an empty resource no canvas

    {
      label: { en: [file.label_or_filename] },
      items: iiif_painting(file.image? ? iiif_image(file) : iiif_binary(file)),
      placeholderCanvas: resource.thumbnail && { items: iiif_painting(iiif_image(resource.thumbnail)) }
    }.compact
  end

  def iiif_painting(body)
    [{ items: [{ motivation: 'painting', body: }] }]
  end

  def iiif_image(file)
    service = { id: stacks_image_url(file.druid, file.filename), type: 'ImageService2' }
    service[:services] = [{ profile: 'http://iiif.io/api/auth/1/login' }] if file.stanford_only?
    service[:services] = [{ profile: 'http://iiif.io/api/auth/1/external' }] if file.view_location_restricted?
    { id: "#{service[:id]}/full/full/0/default.jpg", type: 'Image', format: 'image/jpeg', service: [service] }
  end

  # Public files carry no services, so they are authorized without a probe. Restricted ones answer
  # their probe with a 401 without going out to the network, so the viewer asks for a login.
  def iiif_binary(file)
    body = { id: file.file_url, type: IIIF_TYPES.fetch(file.mimetype.split('/').first, 'Text'), format: file.mimetype }
    access_type = ('stanford' if file.stanford_only?) || ('location-based' if file.view_location_restricted?)
    return body unless access_type

    body.merge(service: [{ id: 'data:application/json,{"status":401}', type: 'AuthProbeService2',
                           service: [{ type: 'AuthAccessService2', profile: 'active', accessType: access_type }] }])
  end
end

RSpec.configure do |config|
  config.include IiifManifestHelper, type: :feature
end
