import Testing

@testable import EchoMobile

/// What a copy on this device goes to the Mac as, from the types of its items.
struct CopyKindTests {
  // Each copy as an app may make it: the types of each item, whether it has text, and what it goes as.
  private static let copies: [(String, [[String]], Bool, CopyKind?)] = [
    ("text", [["public.utf8-plain-text"]], true, .text),
    ("cells with a picture of them", [["public.utf8-plain-text", "public.html", "public.png"]], true, .text),
    ("a photo", [["public.heic", "public.jpeg"]], false, .picture),
    ("a screenshot", [["public.png"]], false, .picture),
    ("two photos", [["public.heic"], ["public.jpeg"]], false, .files),
    ("a document", [["com.adobe.pdf"]], false, .files),
    ("a video", [["com.apple.quicktime-movie"]], false, .files),
    ("a file by its place, with its name as text", [["public.file-url", "public.utf8-plain-text"]], true, .files),
    ("a document and a link", [["com.adobe.pdf"], ["public.url"]], false, nil),
    ("a link alone", [["public.url"]], false, nil),
    ("nothing known", [["dev.theiskaa.unknown"]], false, nil),
    ("nothing", [], false, nil),
  ]

  @Test("a copy goes as files where one names a file here, then as text, then one picture, then as files, else not")
  func kindForEachCopy() {
    for (copy, items, hasText, kind) in Self.copies {
      #expect(CopyKind.of(items, hasText: hasText) == kind, "\(copy)")
    }
  }
}
