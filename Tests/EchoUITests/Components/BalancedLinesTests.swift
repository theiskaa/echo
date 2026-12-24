#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct BalancedLinesTests {
    private static func size(_ view: some View, in width: CGFloat) -> CGSize {
      NSHostingController(rootView: view)
        .sizeThatFits(in: CGSize(width: width, height: 400))
    }

    @Test("words a little too long for one line stand on two about as long, and words that fit one line on that one")
    func twoLikeLines() {
      let words = Text(PreviewStates.ended.body)
        .font(Typography.body)
      let whole = Self.size(words, in: .infinity)
      let room = whole.width * 0.95
      let two = Self.size(BalancedLines { words }, in: room)
      #expect(two.height == Self.size(words, in: room).height)
      #expect(two.height > whole.height)
      #expect(two.width < whole.width * 0.65)
      #expect(Self.size(BalancedLines { words }, in: whole.width) == whole)
    }
  }
#endif
