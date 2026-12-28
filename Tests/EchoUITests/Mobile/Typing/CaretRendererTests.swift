import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct CaretRendererTests {
  // Where the caret stood as the words were drawn, and the line it was on.
  private final class Stand {
    var caret = CGRect.null
    var line = CGRect.null
  }

  // Draws words as the caret's renderer does, telling where its caret stood.
  private struct Probe: TextRenderer {
    let renderer = CaretRenderer(tint: .red, width: 2)
    let stand: Stand

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
      for line in layout {
        for caret in line.compactMap({ renderer.caret(in: $0) }) {
          (stand.caret, stand.line) = (caret, line.typographicBounds.rect)
        }
      }
      renderer.draw(layout: layout, in: &context)
    }
  }

  // Where the caret after the last letter of `word` stands.
  private func stand(after word: String) -> Stand {
    let last = Text(verbatim: String(word.suffix(1)))
      .customAttribute(CaretMark(after: true))
    let stand = Stand()
    let words = Text("\(Text(verbatim: String(word.dropLast())))\(last)")
      .textRenderer(Probe(stand: stand))
    _ = ImageRenderer(content: words).cgImage
    return stand
  }

  @Test("the caret stands where the next letter goes: right of an English word, left of a Hebrew one")
  func caretFollowsTheWriting() {
    let english = stand(after: "hello")
    #expect(!english.caret.isNull)
    #expect(english.caret.minX == english.line.maxX)
    let hebrew = stand(after: "שלום")
    #expect(!hebrew.caret.isNull)
    #expect(hebrew.caret.minX == hebrew.line.minX)
  }
}
