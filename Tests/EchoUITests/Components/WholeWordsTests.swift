#if os(iOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct WholeWordsTests {
    private static func height(_ words: String) -> CGFloat {
      let view = WholeWords(words: words, isEven: true)
        .font(Typography.stateTitle)
        .dynamicTypeSize(.accessibility5)
      let size = UIHostingController(rootView: view)
        .sizeThatFits(in: CGSize(width: 343, height: 2000))
      return size.height
    }

    @Test("at an accessibility size a Mac's name held together stands as large as one with plain spaces")
    func heldTogether() {
      let plain = Self.height("Alexander’s MacBook Pro is locked")
      #expect(Self.height("Alexander’s\u{00A0}MacBook\u{00A0}Pro is locked") == plain)
    }
  }
#endif
