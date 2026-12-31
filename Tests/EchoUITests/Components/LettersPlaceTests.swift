import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct LettersPlaceTests {
  // The text's lines as they drew.
  private final class Drawn {
    var lines: Text.Layout?
  }

  private struct Probe: TextRenderer {
    let drawn: Drawn

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
      drawn.lines = layout
    }
  }

  // Where each letter stands, as it is asked for by the middle of where it drew.
  private func found(_ text: Text, width: CGFloat) throws -> [Int] {
    let drawn = Drawn()
    let words =
      text
      .textRenderer(Probe(drawn: drawn))
      .frame(width: width)
    _ = ImageRenderer(content: words).cgImage
    let lines = try #require(drawn.lines)
    let letters = lines.flatMap(\.self)
      .flatMap(\.self)
      .map(\.typographicBounds.rect)
    return letters.compactMap { lines.unit(at: CGPoint(x: $0.midX, y: $0.midY)) }
  }

  @Test("the letter under a finger is found on any line and across a text's parts, and in words read from the right")
  func finds() throws {
    let parts = Text("\(Text(verbatim: "two beds"))\(Text(verbatim: " on Friday"))")
    #expect(try found(parts, width: 60) == Array(0..<18))
    let hebrew = try found(Text(verbatim: "שלום לכם"), width: 300)
    #expect(hebrew.sorted() == Array(0..<8))
  }

  @Test("beside a line's words, over the text and under it, there is no letter")
  func misses() throws {
    let drawn = Drawn()
    let words = Text(verbatim: "two")
      .textRenderer(Probe(drawn: drawn))
    _ = ImageRenderer(content: words).cgImage
    let lines = try #require(drawn.lines)
    let line = try #require(lines.first).typographicBounds.rect
    let beside = [
      CGPoint(x: line.maxX + 1, y: line.midY), CGPoint(x: line.midX, y: line.minY - 1),
      CGPoint(x: line.midX, y: line.maxY + 1),
    ]
    #expect(beside.allSatisfy { lines.unit(at: $0) == nil })
  }
}
