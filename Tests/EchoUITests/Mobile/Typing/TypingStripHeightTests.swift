#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct TypingStripHeightTests {
    // How tall the strip stands the first time it is laid out, with so many lines kept apart over it.
    private static func height(kept lines: Int, send: String? = nil) -> CGFloat {
      var strip = PreviewStates.stripLine
      strip.attempts = (0..<lines)
        .map { TypingStripAttempt(id: $0, text: "git status", send: send) }
      return NSHostingController(rootView: TypingStrip(state: strip) { _ in })
        .sizeThatFits(in: CGSize(width: 377, height: 1000))
        .height
    }

    @Test("the field stands one line tall as it comes")
    func oneLine() {
      let text = Text(verbatim: " ")
        .font(Typography.body)
      let line = NSHostingController(rootView: text)
        .sizeThatFits(in: CGSize(width: 377, height: 1000))
        .height
      #expect(Self.height(kept: 0) == TypingRowLayout.line(text: line))
    }

    @Test("the ✓ on words said and not sent, as large as a talk's, makes their line no taller")
    func sends() {
      #expect(Self.height(kept: 1, send: "Send") == Self.height(kept: 1))
    }

    @Test("text kept apart stands at its whole height as it comes, up to where it scrolls")
    func atOnce() {
      let one = Self.height(kept: 1)
      #expect(one - Self.height(kept: 0) > ControlLayout.largeButton)
      #expect(Self.height(kept: 2) > one)
      #expect(Self.height(kept: 9) == Self.height(kept: 8))
    }
  }
#endif
