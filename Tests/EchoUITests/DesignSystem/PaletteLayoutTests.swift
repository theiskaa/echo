import SwiftUI
import Testing

@testable import EchoUI

struct PaletteLayoutTests {
  @Test("on a phone the panel stands at the room's top, over the page's bar, as wide as it less its margins")
  func phone() {
    let place = PaletteLayout.panel(room: CGSize(width: 402, height: 500), width: PaletteLayout.width)
    #expect(place.top == -PaletteLayout.overBar)
    #expect(place.width == 402 - PaletteLayout.edge * 2)
    #expect(place.height == 500 + PaletteLayout.overBar - PaletteLayout.edge)
    #expect(place.rows == place.height)
  }

  @Test("on a wide room the panel hangs an eighth down at its own width, its rows never past their most")
  func wide() {
    let place = PaletteLayout.panel(room: CGSize(width: 820, height: 1_100), width: PaletteLayout.width)
    let share = 1_100 * PaletteLayout.topShare
    #expect(place.top == share.rounded())
    #expect(place.width == PaletteLayout.width)
    #expect(place.rows == PaletteLayout.most)
  }

  @Test("a keyboard coming up shortens the panel to its top and leaves where the panel hangs as it was")
  func keyboard() {
    let room = CGSize(width: 820, height: 1_100)
    let open = PaletteLayout.panel(room: room, width: PaletteLayout.width)
    let typing = PaletteLayout.panel(room: room, keyboard: 600, width: PaletteLayout.width)
    #expect(typing.top == open.top)
    #expect(typing.height == 1_100 - 600 - open.top - PaletteLayout.edge)
  }

  @Test("an iPad's narrow window takes the phone's panel, and large text never makes it wider than the room")
  func narrowAndLargeText() {
    #expect(PaletteLayout.compact(375))
    #expect(!PaletteLayout.compact(PaletteLayout.compactUnder))
    let place = PaletteLayout.panel(room: CGSize(width: 540, height: 700), width: 900)
    #expect(place.width == 540 - PaletteLayout.edge * 2)
  }

  @Test("a room too short for the panel still keeps one row, under a keyboard and at the largest text")
  func shortRoom() {
    let room = CGSize(width: 402, height: 120)
    let place = PaletteLayout.panel(room: room, keyboard: 115, width: PaletteLayout.width)
    #expect(place.height == .zero)
    #expect(place.rows == PaletteLayout.least)
  }

  @Test("on a narrow room the capsule field, close button and lit row stand concentric with the panel's corners")
  func concentricOnAPhone() {
    let inner = PaletteLayout.compactRadius - PaletteLayout.inset
    #expect(inner == PaletteLayout.row / 2)
  }
}
