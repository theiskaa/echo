#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct CapsuleButtonStyleTests {
    @Test("a page's button that fills its room is never wider than it, however narrow, as on a small phone's card")
    func fillsNarrowRoom() {
      let button = Button("Try") {}
        .buttonStyle(.capsule(.primary, .page, fills: true))
      let room = CGSize(width: ControlLayout.pageButtonMinWidth - 40, height: 100)
      let size = NSHostingController(rootView: button)
        .sizeThatFits(in: room)
      #expect(size.width == room.width)
    }
  }
#endif
