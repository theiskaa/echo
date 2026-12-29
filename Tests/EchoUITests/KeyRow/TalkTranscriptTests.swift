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

  @Test("a word at a line's end stays there as the next is heard, though that stands alone on a line of its own")
  func staysPut() throws {
    let words = "please move the meeting"
    let text = Text(words)
      .font(Typography.talkWords)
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

  private func drawn(_ words: String, width: CGFloat) throws -> CGImage {
    var talk = PreviewStates.talkListening
    talk.settled = words
    let renderer = ImageRenderer(
      content: TalkTranscript(talk: talk, look: .pad)
        .frame(width: width, height: TalkLayout.height(lines: TalkLayout.leastLines, at: .large))
    )
    return try #require(renderer.cgImage)
  }
}
