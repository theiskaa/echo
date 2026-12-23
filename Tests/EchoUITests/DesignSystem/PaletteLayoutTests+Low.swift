#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoUI

  extension PaletteLayoutTests {
    // An iPhone on its side, its height clear of the home indicator, and how much of that Echo's keyboard covers.
    private static let sideways = CGSize(width: 750, height: 381)
    private static let keyboard: CGFloat = 188

    @Test("on a phone on its side the panel hangs by the screen's edge at its own width, and an eighth down on an iPad")
    func low() {
      let place = PaletteLayout.panel(room: Self.sideways, width: PaletteLayout.width)
      #expect(place.top == PaletteLayout.edge)
      #expect(place.width == PaletteLayout.width)
      let tablet = PaletteLayout.panel(room: CGSize(width: 1133, height: 700), width: PaletteLayout.width)
      #expect(tablet.top > PaletteLayout.edge)
    }

    @Test("at the largest text a phone on its side still shows a command, whole and under its title, over the keyboard")
    func lowAtTheLargestText() {
      let size = UIContentSizeCategory(PaletteLayout.largestText(in: Self.sideways.height))
      let row = UIFontMetrics(forTextStyle: .body)
        .scaledValue(for: PaletteLayout.row, compatibleWith: UITraitCollection(preferredContentSizeCategory: size))
      let place = PaletteLayout.panel(room: Self.sideways, keyboard: Self.keyboard, width: PaletteLayout.width)
      let title = PaletteLayout.headingAbove + row / 2 + PaletteLayout.headingUnder
      #expect(place.height - row - PaletteLayout.inset * 2 >= title + row)
    }
  }
#endif
