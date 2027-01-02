#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct EqualWidthsTests {
    private func width(in room: CGFloat, least: CGFloat = 0, fills: Bool) -> CGFloat {
      let row = EqualWidths(spacing: 10, least: least, fills: fills) {
        ForEach([40, 100], id: \.self) { ideal in
          Color.clear
            .frame(idealWidth: ideal, maxWidth: .infinity)
        }
      }
      return NSHostingController(rootView: row)
        .sizeThatFits(in: CGSize(width: room, height: 50))
        .width
    }

    @Test("two side by side are each as wide as the wider needs, or share the least or the whole room, never past it")
    func widths() {
      #expect(width(in: 500, fills: false) == 210)
      #expect(width(in: 500, least: 300, fills: false) == 300)
      #expect(width(in: 500, fills: true) == 500)
      #expect(width(in: 150, least: 300, fills: false) == 150)
    }
  }
#endif
