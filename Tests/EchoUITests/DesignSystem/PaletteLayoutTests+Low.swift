#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  extension PaletteLayoutTests {
    // An iPhone on its side, its height clear of the home indicator, and how much of that Echo's keyboard covers.
    private static let sideways = CGSize(width: 750, height: 381)
    private static let keyboard: CGFloat = 188

    @Test("on a phone on its side the panel hangs by the screen's edge at its own width, on a small iPad under the bar")
    func low() {
      let place = PaletteLayout.panel(room: Self.sideways, width: PaletteLayout.width)
      #expect(place.top == PaletteLayout.edge)
      #expect(place.width == PaletteLayout.width)
      let tablet = PaletteLayout.panel(room: CGSize(width: 1133, height: 700), width: PaletteLayout.width)
      #expect(tablet.top == PaletteLayout.underBar)
    }

    @Test("the panel hangs at the top of a room where a keyboard leaves it fewer than three rows")
    func crowded() {
      let folded = CGSize(width: 620, height: 466)
      for (room, top) in [
        (folded, PaletteLayout.edge),
        (CGSize(width: 951, height: 600), PaletteLayout.edge),
        (CGSize(width: 1133, height: 700), PaletteLayout.underBar),
      ] {
        #expect(PaletteLayout.panel(room: room, width: PaletteLayout.width).top == top)
      }
      #expect(!PaletteLayout.crowded(CGSize(width: 402, height: 500)))
    }

    @Test("on an iPad on its side four commands under two titles show over the keyboard, which moves only the foot")
    func fourOverAnIPadsKeyboard() {
      let room = CGSize(width: 1180, height: 768)
      let open = PaletteLayout.panel(room: room, width: PaletteLayout.width)
      let typing = PaletteLayout.panel(room: room, keyboard: PaletteLayout.keyboardMost, width: PaletteLayout.width)
      let words = UIFont.preferredFont(forTextStyle: .footnote).lineHeight
      let title = PaletteLayout.headingAbove + words + PaletteLayout.headingUnder
      #expect(typing.top == open.top)
      #expect(typing.height - PaletteLayout.row - PaletteLayout.inset * 2 >= title * 2 + PaletteLayout.row * 4)
    }

    @Test(
      "at the largest text a phone or an iPad on its side still shows a command, whole under its title, over the keyboard",
      arguments: [
        (Self.sideways, Self.keyboard),
        (CGSize(width: 1133, height: 692), PaletteLayout.keyboardMost),
        (CGSize(width: 1180, height: 768), PaletteLayout.keyboardMost),
        (CGSize(width: 1376, height: 980), PaletteLayout.keyboardMost),
      ]
    )
    func lowAtTheLargestText(room: CGSize, keyboard: CGFloat) {
      let size = UIContentSizeCategory(PaletteLayout.largestText(in: room))
      let row = UIFontMetrics(forTextStyle: .body)
        .scaledValue(for: PaletteLayout.row, compatibleWith: UITraitCollection(preferredContentSizeCategory: size))
      let place = PaletteLayout.panel(room: room, keyboard: keyboard, width: PaletteLayout.width)
      let title = PaletteLayout.headingAbove + row / 2 + PaletteLayout.headingUnder
      #expect(place.height - row - PaletteLayout.inset * 2 >= title + row)
    }
  }
#endif
