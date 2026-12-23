#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  @MainActor
  struct NoteCardTests {
    @Test("a tip about pasting is no taller than the ground it asks for under an iPhone's keys, at any text size")
    func underTheKeys() {
      for size in DynamicTypeSize.allCases {
        for tip in [PreviewStates.pasteTip, PreviewStates.pasteMissedTip] {
          let card = NoteCard(note: tip.note)
            .environment(\.dynamicTypeSize, size)
          let fitted = UIHostingController(rootView: card)
            .sizeThatFits(in: CGSize(width: 359, height: 1000))
          #expect(fitted.height <= NoteCardLayout.leastUnder(at: size))
        }
      }
    }
  }
#endif
