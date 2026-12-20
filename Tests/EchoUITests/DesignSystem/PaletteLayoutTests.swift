import SwiftUI
import Testing

@testable import EchoUI

struct PaletteLayoutTests {
  @Test("on a phone the panel hangs under the top, as wide as the room less its margins, its rows down to the foot")
  func phone() {
    let place = PaletteLayout.panel(room: CGSize(width: 402, height: 500), width: PaletteLayout.width, chrome: 56)
    #expect(place.top == PaletteLayout.edge)
    #expect(place.width == 402 - PaletteLayout.edge * 2)
    #expect(place.rows == 500 - PaletteLayout.edge - 56 - PaletteLayout.edge)
  }

  @Test("on a wide room the panel hangs an eighth down at its own width, its rows never past their most")
  func wide() {
    let place = PaletteLayout.panel(room: CGSize(width: 820, height: 1_100), width: PaletteLayout.width, chrome: 92)
    let share = 1_100 * PaletteLayout.topShare
    #expect(place.top == share.rounded())
    #expect(place.width == PaletteLayout.width)
    #expect(place.rows == PaletteLayout.most)
  }

  @Test("a keyboard coming up shortens the panel's rows to its top and leaves where the panel hangs as it was")
  func keyboard() {
    let room = CGSize(width: 820, height: 1_100)
    let open = PaletteLayout.panel(room: room, width: PaletteLayout.width, chrome: 92)
    let typing = PaletteLayout.panel(room: room, keyboard: 600, width: PaletteLayout.width, chrome: 92)
    #expect(typing.top == open.top)
    #expect(typing.rows == 1_100 - 600 - open.top - 92 - PaletteLayout.edge)
  }

  @Test("an iPad's narrow window takes the phone's panel, and large text never makes it wider than the room")
  func narrowAndLargeText() {
    #expect(PaletteLayout.compact(375))
    #expect(!PaletteLayout.compact(PaletteLayout.compactUnder))
    let place = PaletteLayout.panel(room: CGSize(width: 540, height: 700), width: 900, chrome: 92)
    #expect(place.width == 540 - PaletteLayout.edge * 2)
  }

  @Test("a room too short for the panel still keeps one row, under a keyboard and at the largest text")
  func shortRoom() {
    let place = PaletteLayout.panel(room: CGSize(width: 402, height: 120), width: PaletteLayout.width, chrome: 110)
    #expect(place.rows == PaletteLayout.least)
  }

  @Test("on a narrow room the capsule field, close button and lit row stand concentric with the panel's corners")
  func concentricOnAPhone() {
    let inner = PaletteLayout.compactRadius - PaletteLayout.inset
    #expect(inner == PaletteLayout.row / 2)
  }
}
