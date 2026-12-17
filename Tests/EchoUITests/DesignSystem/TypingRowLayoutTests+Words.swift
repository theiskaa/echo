#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  extension TypingRowLayoutTests {
    // The field's type at the Mac's size, then at two of a phone's: body at its largest standard size, and at its
    // largest accessibility size, which the Mac doesn't scale to.
    private static let types: [Font] = [Typography.body, .system(size: 28), .system(size: 53)]
    private static let width: CGFloat = 240

    @Test("one line of words stands a line tall in the field at every text size, across it")
    @MainActor
    func oneLineMeasured() {
      for font in Self.types {
        let line = height(Text(verbatim: "Hello"), font: font)
        let laid = words(Text(verbatim: "Hello"), font: font)
        #expect(laid.size == CGSize(width: Self.width, height: line))
        #expect(laid.words == CGRect(x: 0, y: 0, width: Self.width, height: line))
      }
    }

    @Test("words on more lines stand as tall as their lines, up to the ruler's at every text size")
    @MainActor
    func linesMeasured() {
      for font in Self.types {
        let most = height(Text(verbatim: TypingRowLayout.ruler), font: font)
        for count in 1...TypingRowLayout.mostLines {
          let typed = lines(count)
          let laid = words(Text(verbatim: typed), font: font)
          #expect(laid.size.height == height(Text(verbatim: typed), font: font))
          #expect(laid.size.height <= most)
          #expect(laid.words.maxY == laid.size.height)
        }
        #expect(words(Text(verbatim: lines(TypingRowLayout.mostLines)), font: font).size.height == most)
      }
    }

    @Test(
      "past the most lines the field stands at the ruler's height, the words' last line on its foot, the start above"
    )
    @MainActor
    func heightLimit() {
      for font in Self.types {
        let most = height(Text(verbatim: TypingRowLayout.ruler), font: font)
        let typed = lines(9)
        let laid = words(Text(verbatim: typed), font: font)
        #expect(laid.size.height == most)
        #expect(laid.words.maxY == most)
        #expect(laid.words.height == height(Text(verbatim: typed), font: font))
        #expect(laid.words.minY < .zero)
      }
    }

    @Test("a long line wraps at the field's width and grows it a line at a time")
    @MainActor
    func wraps() {
      let font = Typography.body
      let line = height(Text(verbatim: "Hello"), font: font)
      let long = String(repeating: "word ", count: 40)
      let laid = words(Text(verbatim: long), font: font)
      #expect(laid.size.height > line)
      #expect(laid.size.height <= height(Text(verbatim: TypingRowLayout.ruler), font: font))
    }

    @Test("a composition underlined and the caret's mark stand as tall as the same words plain, at every text size")
    @MainActor
    func markedMeasured() {
      let state = TypingStripState(
        waiting: "Hello ",
        composing: "wor",
        after: "ld",
        note: nil,
        send: "",
        sendAndReturn: "",
        canSend: true,
        caret: 9
      )
      let composed = state.composed
      let characters = composed.characters
      let mark = characters.index(characters.startIndex, offsetBy: 8)
      let end = characters.index(after: mark)
      let before = Text(AttributedString(composed[composed.startIndex..<mark]))
      let marked = Text(AttributedString(composed[mark..<end]))
        .customAttribute(CaretMark(after: true))
      let rest = Text(AttributedString(composed[end...]))
      for font in Self.types {
        let plain = words(Text(verbatim: "Hello world"), font: font)
        #expect(words(Text(composed), font: font) == plain)
        #expect(words(Text("\(before)\(marked)\(rest)"), font: font) == plain)
      }
    }

    // `count` lines of words.
    private func lines(_ count: Int) -> String {
      (1...count)
        .map { "Line \($0)" }
        .joined(separator: "\n")
    }

    // How tall `text` stands in `font`, as AppKit lays it out.
    @MainActor
    private func height(_ text: Text, font: Font) -> CGFloat {
      NSHostingView(rootView: text.font(font))
        .fittingSize
        .height
    }

    // The words as the field lays them out at its width in `font`, with the ruler after them: the size it takes, and
    // where the words stand in it.
    @MainActor
    private func words(_ text: Text, font: Font) -> TypingWordsFrame {
      let frame = TypingWordsFrame()
      let field = TypingWordsLayout {
        text
          .font(font)
          .frame(maxWidth: .infinity, alignment: .leading)
          .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(TypingWordsFrame.space))
          } action: { words in
            frame.words = words
          }
        Text(verbatim: TypingRowLayout.ruler)
          .font(font)
          .hidden()
      }
      .coordinateSpace(.named(TypingWordsFrame.space))
      .frame(width: Self.width)
      let host = NSHostingView(rootView: field)
      frame.size = host.fittingSize
      host.frame = CGRect(origin: .zero, size: frame.size)
      host.layoutSubtreeIfNeeded()
      return frame
    }
  }
#endif
