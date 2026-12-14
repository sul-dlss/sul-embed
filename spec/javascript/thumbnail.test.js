import Thumbnail from "@/modules/thumbnail.js"

describe("Thumbnail", () => {
  it("build returns expected markup with Stanford only and restriction", () => {
    const thumb = new Thumbnail({
      fileUri: "http://example.com/file",
      isStanfordOnly: true,
      thumbnailUrl: null,
      defaultIcon: "icon-class",
      isLocationRestricted: true,
      isSelected: true,
      fileLabel:
        "A very long label that should be truncated properly in the markup",
    })

    const html = thumb.build(0)
    expect(html).toContain("sul-embed-thumb-stanford-only")
    expect(html).toContain("(Restricted)")
    expect(html).toContain("default-thumbnail-icon")
    expect(html).toContain("active")
  })

  it("highlights the entry the viewer opened on, whatever its position", () => {
    const build = isSelected =>
      new Thumbnail({ fileLabel: "label", isSelected }).build(3)

    expect(build(true)).toContain("active")
    expect(build(false)).not.toContain("active")
  })

  it("escapes the label and URLs", () => {
    const html = new Thumbnail({
      fileUri: 'http://example.com/"file"',
      fileLabel: "<b>Notes & more</b>",
    }).build(0)
    expect(html).toContain("&lt;b&gt;Notes &amp; more&lt;/b&gt;")
    expect(html).toContain('data-url="http://example.com/&quot;file&quot;"')
  })

  it("truncateWithEllipsis truncates text correctly", () => {
    const thumb = new Thumbnail({})
    const shortText = "short"
    expect(thumb.truncateWithEllipsis(shortText, 10)).toBe("short")
    const longText = "a".repeat(20)
    expect(thumb.truncateWithEllipsis(longText, 10)).toBe("aaaaaaaaa&hellip;")
  })
})
