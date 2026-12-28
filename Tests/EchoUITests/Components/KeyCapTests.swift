#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  struct KeyCapTests {
    @Test("a key's cap grows with the person's text size, as the words beside it do")
    func grows() {
      let heights = [DynamicTypeSize.large, .accessibility5].map { size in
        let cap = KeyCap(keys: "⌘ Esc")
          .environment(\.dynamicTypeSize, size)
        return UIHostingController(rootView: cap)
          .sizeThatFits(in: CGSize(width: 400, height: 400))
          .height
      }
      #expect(heights == heights.sorted())
      #expect(heights.first != heights.last)
    }
  }
#endif
