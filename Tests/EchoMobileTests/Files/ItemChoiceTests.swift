import Testing

@testable import EchoMobile

/// How an item another app hands Echo is taken, from the types it offers: the first that is a file, else a picture.
struct ItemChoiceTests {
  // Each item as an app may offer it: its types best first, whether it has a file's name, whether it reads as a
  // picture, and how it is taken.
  private static let pdf = ItemChoice.file("com.adobe.pdf")

  private static let items: [(String, [String], Bool, Bool, ItemChoice?)] = [
    ("a photo", ["public.heic", "public.jpeg"], true, true, .file("public.heic")),
    ("a Live Photo", ["com.apple.live-photo-bundle", "public.heic", "public.jpeg"], true, true, .file("public.heic")),
    ("a video", ["com.apple.quicktime-movie", "public.mpeg-4"], true, false, .file("com.apple.quicktime-movie")),
    ("a document", ["com.adobe.pdf"], true, false, .file("com.adobe.pdf")),
    ("a folder", ["public.folder"], true, false, .file("public.folder")),
    ("a text file", ["public.plain-text"], true, false, .file("public.plain-text")),
    ("an image from a page", ["public.url", "public.png"], false, true, .file("public.png")),
    ("a link", ["public.url", "public.utf8-plain-text"], false, false, nil),
    ("selected text", ["public.utf8-plain-text", "public.html"], false, false, nil),
    ("a picture with no file", ["dev.theiskaa.unknown-image"], false, true, .picture),
    ("nothing known", ["dev.theiskaa.unknown"], true, false, nil),
    ("a document by its place", ["public.file-url", "public.utf8-plain-text", "com.adobe.pdf"], true, false, pdf),
    ("only a name by its place", ["public.file-url", "public.utf8-plain-text"], true, false, nil),
  ]

  @Test("an item goes as the first type it offers that is a file, else as a picture, and a link or text never goes")
  func choiceForEachType() {
    for (item, types, named, loadsPicture, choice) in Self.items {
      #expect(ItemChoice.of(types, named: named, loadsPicture: loadsPicture) == choice, "\(item)")
    }
  }

  @Test("a named file goes as the type its extension says, though its app lists its name or a preview before it")
  func choiceByExtension() {
    let page = ["public.file-url", "public.utf8-plain-text", "public.html"]
    #expect(ItemChoice.of(page, named: true, ending: "html", loadsPicture: false) == .file("public.html"))
    let notes = ["public.png", "public.plain-text"]
    #expect(ItemChoice.of(notes, named: true, ending: "txt", loadsPicture: true) == .file("public.plain-text"))
    #expect(ItemChoice.of(notes, named: true, ending: "zzz", loadsPicture: true) == .file("public.png"))
    #expect(ItemChoice.of(["public.png"], named: true, ending: "txt", loadsPicture: true) == .file("public.png"))
    let placed = ["public.file-url", "public.utf8-plain-text"]
    #expect(ItemChoice.of(placed, named: true, ending: "txt", loadsPicture: false) == nil)
    let text = ItemChoice.file("public.plain-text")
    #expect(ItemChoice.of(placed + ["public.plain-text"], named: true, ending: "txt", loadsPicture: false) == text)
  }

  @Test("a Live Photo's bundle is passed over for the photo in it, by the table alone")
  func livePhotoPassedOver() {
    #expect(ItemChoice.passedOver.contains("com.apple.live-photo-bundle"))
    #expect(ItemChoice.of(["com.apple.live-photo-bundle"], named: true, loadsPicture: false) == nil)
  }

  @Test("a file's copy takes its app's name with the type's extension where it has none, and keeps one it has")
  @MainActor
  func fileNames() {
    let heic = ItemChoice.file("public.heic")
    let pdf = ItemChoice.file("com.adobe.pdf")
    let jpeg = ItemChoice.file("public.jpeg")
    #expect(heic.fileName(named: "IMG_0001") == "IMG_0001.heic")
    #expect(pdf.fileName(named: "report.pdf") == "report.pdf")
    #expect(jpeg.fileName(named: "Photo.JPG") == "Photo.JPG")
    #expect(pdf.fileName(named: "Mr. Smith") == "Mr. Smith.pdf")
    #expect(heic.fileName(named: nil) == nil)
    #expect(heic.fileName(named: "") == nil)
  }

  @Test("a name an app gives is made one short file name, never a path, before its extension")
  @MainActor
  func safeNames() throws {
    let jpeg = ItemChoice.file("public.jpeg")
    #expect(jpeg.fileName(named: "April/June") == "April-June.jpeg")
    #expect(jpeg.fileName(named: "../../secret") == "-..-secret.jpeg")
    #expect(jpeg.fileName(named: "...") == nil)
    let long = try #require(jpeg.fileName(named: String(repeating: "a", count: 400)))
    #expect(long.utf8.count <= 255)
    #expect(long.hasSuffix(".jpeg"))
    #expect(ItemChoice.picture.fileName(named: "a:b/c") == "a-b-c.png")
  }

  @Test("a picture's copy is a PNG of its app's name, or named as a pasted picture is")
  @MainActor
  func pictureNames() {
    #expect(ItemChoice.picture.fileName(named: "IMG_0002.heic") == "IMG_0002.png")
    #expect(ItemChoice.picture.fileName(named: "Sunset") == "Sunset.png")
    #expect(ItemChoice.picture.fileName(named: nil) == "Picture.png")
  }
}
