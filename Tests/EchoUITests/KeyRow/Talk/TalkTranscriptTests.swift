import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct TalkTranscriptTests {
  @Test("however long the person talks the newest words are in sight, and the first ones no longer")
  func newestInSight() throws {
    let long = Array(repeating: "stream", count: 12)
    let whole = try drawn(["first"] + long + ["last"])
    #expect(try whole != drawn(["first"] + long + ["end"]))
    #expect(try whole == drawn(["start"] + long + ["last"]))
  }

  @Test("words that fit show whole, the first as well as the newest")
  func fits() throws {
    let whole = try drawn(["first", "last"])
    #expect(try whole != drawn(["start", "last"]))
    #expect(try whole != drawn(["first", "end"]))
  }

  @Test("how to send the words shows only once there are some")
  func hintWaits() throws {
    var other = PreviewStates.talkListening
    other.hint = "Something else"
    #expect(try pixels(drawn(PreviewStates.talkListening)) == pixels(drawn(other)))
    (other.settled, other.open) = (PreviewStates.talkWords.settled, PreviewStates.talkWords.open)
    #expect(try pixels(drawn(PreviewStates.talkWords)) != pixels(drawn(other)))
  }

  @Test("a word at a line's end stays there as the next is heard, though that stands alone on a line of its own")
  func staysPut() throws {
    let words = "please move the meeting"
    let text = Text(words)
      .font(Typography.talkWords(.standard))
    let line = try #require(ImageRenderer(content: text).cgImage)
    // Room for the words and no more.
    let width = CGFloat(line.width) + TalkLayout.padding * 2 + 1
    let top = CGRect(x: 0, y: 0, width: width, height: TalkLayout.padding + CGFloat(line.height))
    let before = try drawn(words, width: width)
    let after = try drawn(words + " a", width: width)
    #expect(try pixels(before.cropping(to: top)) == pixels(after.cropping(to: top)))
  }

  @Test("a card is a line tall until more is said, grows with the words, and stops at the most its room holds")
  func cardGrows() throws {
    #expect(try card("", lines: 3) == card("a word", lines: 3))
    let spoken = ["word", "word\nword", "word\nword\nword", "word\nword\nword\nword"]
    let tall = try spoken.map { try card($0, lines: 3) }
    #expect(tall[0] < tall[1] && tall[1] < tall[2] && tall[2] == tall[3])
    #expect(try card("one\ntwo\nthree", lines: 2) == tall[1])
    #expect(TalkLayout.lines(in: TalkLayout.height(lines: 2, at: .large), at: .large) == 2)
    #expect(TalkLayout.lines(in: .zero, at: .large) == 1)
  }

  @Test("a line of words at any size stands in the room counted for it, on the pad and in the row's own line")
  func linesFit() throws {
    for typeSize in DynamicTypeSize.allCases where typeSize <= KeyRowLayout.largestText {
      for size in TalkSize.allCases {
        let none = TalkLayout.height(lines: 0, at: typeSize, words: size)
        let one = TalkLayout.height(lines: 1, at: typeSize, words: size) - none
        #expect(try height(Typography.talkWords(size), at: typeSize) <= one, "\(size) at \(typeSize)")
      }
    }
    let row = KeyRowFit.height(key: KeyRowLayout.key)
    #expect(try height(Typography.talkLine(.largest), at: .large) <= row)
  }

  @Test("at every size the newest words are in sight on a pad with room for two lines of them")
  func newestAtEverySize() throws {
    for size in TalkSize.allCases {
      let words = "first " + String(repeating: "stream ", count: 40)
      #expect(try pixels(drawn(words + "last", width: 300, size)) != pixels(drawn(words + "end", width: 300, size)))
    }
  }

  @Test("words of any script are drawn whole once they came")
  func whole() throws {
    for words in ["two beds", "दो बिस्तर शुक्रवार को", "اطلب من الكوخ", "👨‍👩‍👧 🇳🇴 done"] {
      let plain = Text(words)
      let arrived = plain.textRenderer(TalkWordsArrive(words))
      #expect(
        try pixels(ImageRenderer(content: arrived).cgImage) == pixels(ImageRenderer(content: plain).cgImage),
        "\(words)"
      )
    }
  }

  // How tall a card of the words stands, however little room is offered it, as over the keys row.
  private func card(_ words: String, lines: Int) throws -> CGFloat {
    var talk = PreviewStates.talkListening
    talk.settled = words
    let shown = TalkTranscript(talk: talk, look: .card(lines: lines))
      .frame(width: 300)
    let renderer = ImageRenderer(content: shown)
    renderer.proposedSize = ProposedViewSize(width: 300, height: .zero)
    return CGFloat(try #require(renderer.cgImage).height) / renderer.scale
  }

  // The words a line each, on a pad with room for two.
  private func drawn(_ lines: [String]) throws -> Data {
    try pixels(drawn(lines.joined(separator: "\n"), width: 300))
  }

  private func pixels(_ image: CGImage?) throws -> Data {
    try #require(image?.dataProvider?.data) as Data
  }

  private func height(_ font: Font, at typeSize: DynamicTypeSize) throws -> CGFloat {
    let line = Text("Ågj")
      .font(font)
      .dynamicTypeSize(typeSize)
    return CGFloat(try #require(ImageRenderer(content: line).cgImage).height)
  }

  private func drawn(_ words: String, width: CGFloat, _ size: TalkSize = .standard) throws -> CGImage {
    var talk = PreviewStates.talkListening
    talk.settled = words
    talk.size = size
    return try drawn(talk, width: width)
  }

  private func drawn(_ talk: TalkState, width: CGFloat = 300) throws -> CGImage {
    let renderer = ImageRenderer(
      content: TalkTranscript(talk: talk, look: .pad)
        .frame(width: width, height: TalkLayout.height(lines: TalkLayout.leastLines, at: .large, words: talk.size))
    )
    return try #require(renderer.cgImage)
  }
}
