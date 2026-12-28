import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct EvenWordsTests {
  private static func size(
    of content: some View,
    in room: CGFloat? = nil,
    font: Font = Typography.body
  ) throws -> CGSize {
    let renderer = ImageRenderer(content: content.font(font))
    renderer.proposedSize = ProposedViewSize(width: room, height: nil)
    let drawn = try #require(renderer.cgImage)
    return CGSize(width: drawn.width, height: drawn.height)
  }

  @Test("words a little too long for one line stand on two about as long, and words that fit one line on that one")
  func twoLikeLines() throws {
    let words = PreviewStates.ended.body
    let whole = try Self.size(of: Text(words))
    let room = whole.width * 0.95
    let two = try Self.size(of: EvenWords(words), in: room)
    let broken = try Self.size(of: Text(words), in: room)
    #expect(two.height == broken.height)
    #expect(two.height > whole.height)
    #expect(two.width < whole.width * 0.65)
    #expect(try Self.size(of: EvenWords(words), in: whole.width) == whole)
  }

  @Test(
    "words are made even without breaking the longest, a title's of the introduction and a visit's at a large size",
    arguments: [
      ("Welcome to Echo", "Welcome", Typography.introductionTitle),
      ("Connecting to Studio", "Connecting", Font.system(size: 47, weight: .bold)),
    ]
  )
  func wholeWords(words: String, longest: String, font: Font) throws {
    let word = try Self.size(of: Text(longest), font: font)
    let even = try Self.size(of: EvenWords(words), in: word.width * 1.5, font: font)
    #expect(even.width >= word.width)
  }

  #if os(macOS)
    @Test("VoiceOver hears the words once, and as a heading where they are one")
    func spokenOnce() {
      let title = EvenWords("Connecting to Studio")
        .accessibilityAddTraits(.isHeader)
      #expect(UnseenWindow.spoken(in: title, size: CGSize(width: 300, height: 200)) == ["Connecting to Studio"])
    }
  #endif
}
