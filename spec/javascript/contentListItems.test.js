import contentListItems from "@/modules/content_list_items.js"

const painting = body => [{ items: [{ motivation: "painting", body }] }]

const probe = accessService => [
  {
    id: "https://stacks.stanford.edu/iiif/auth/v2/probe?id=x",
    type: "AuthProbeService2",
    service: [{ type: "AuthAccessService2", ...accessService }],
  },
]

const imageService = (id, services) => [
  { id, type: "ImageService2", ...(services && { services }) },
]

const iiifImage = (name, services) => {
  const id = `https://stacks.stanford.edu/image/iiif/bc123df4567%2F${name}`
  return {
    id: `${id}/full/full/0/default.jpg`,
    type: "Image",
    format: "image/jpeg",
    service: imageService(id, services),
  }
}

// Shaped like purl's IIIF v3 manifests
const manifest = {
  items: [
    {
      label: { en: ["Tape 1"] },
      items: painting({
        id: "https://stacks.stanford.edu/file/bc123df4567/tape_1.mp4",
        type: "Video",
        format: "video/mp4",
        service: probe({ profile: "active", accessType: "stanford" }),
      }),
      placeholderCanvas: { items: painting(iiifImage("tape_1_img")) },
    },
    {
      label: { en: ["Interview"] },
      items: painting({
        id: "https://stacks.stanford.edu/file/bc123df4567/interview.m4a",
        type: "Sound",
        format: "audio/mp4",
        service: probe({ profile: "active", accessType: "location-based" }),
      }),
    },
    {
      label: { en: ["Program notes"] },
      items: painting({
        id: "https://stacks.stanford.edu/file/bc123df4567/notes.pdf",
        type: "Text",
        format: "application/pdf",
        service: probe({ profile: "external" }),
      }),
    },
    {
      label: { en: ["Tape box"] },
      items: painting(
        iiifImage("box", [{ profile: "http://iiif.io/api/auth/1/login" }]),
      ),
    },
    {
      label: { en: ["data.zip"] },
      items: painting({
        id: "https://stacks.stanford.edu/file/bc123df4567/data.zip",
        type: "Dataset",
        format: "application/zip",
        service: probe({ profile: "external" }),
      }),
    },
  ],
}

describe("contentListItems", () => {
  const items = contentListItems(manifest, [
    "video/",
    "audio/",
    "image/",
    "application/pdf",
  ])

  it("lists the canvases painted with one of the formats, in order", () => {
    expect(items.map(item => item.fileLabel)).toEqual([
      "Tape 1",
      "Interview",
      "Program notes",
      "Tape box",
    ])
  })

  it("describes a Stanford only video with a placeholder thumbnail", () => {
    expect(items[0]).toEqual({
      fileUri: "https://stacks.stanford.edu/file/bc123df4567/tape_1.mp4",
      fileLabel: "Tape 1",
      thumbnailUrl:
        "https://stacks.stanford.edu/image/iiif/bc123df4567%2Ftape_1_img/square/74,73/0/default.jpg",
      defaultIcon: "video-thumbnail-icon",
      isStanfordOnly: true,
      isLocationRestricted: false,
    })
  })

  it("describes location restricted audio without a thumbnail", () => {
    expect(items[1]).toMatchObject({
      thumbnailUrl: null,
      defaultIcon: "audio-thumbnail-icon",
      isStanfordOnly: false,
      isLocationRestricted: true,
    })
  })

  it("describes a public PDF", () => {
    expect(items[2]).toMatchObject({
      defaultIcon: "pdf-thumbnail-icon",
      isStanfordOnly: false,
      isLocationRestricted: false,
    })
  })

  it("uses an image as its own thumbnail and reads its IIIF Auth v1 service", () => {
    expect(items[3]).toMatchObject({
      fileUri:
        "https://stacks.stanford.edu/image/iiif/bc123df4567%2Fbox/full/full/0/default.jpg",
      thumbnailUrl:
        "https://stacks.stanford.edu/image/iiif/bc123df4567%2Fbox/square/74,73/0/default.jpg",
      isStanfordOnly: true,
    })
  })

  it("lists only PDFs for the document viewer", () => {
    expect(
      contentListItems(manifest, ["application/pdf"]).map(item => item.fileUri),
    ).toEqual(["https://stacks.stanford.edu/file/bc123df4567/notes.pdf"])
  })
})
