import SwiftUI
import Testing

@testable import EchoUI

struct PaletteLayoutTests {
  @Test("the card fits whatever room the window leaves it, a keyboard up and large text included, under the least gap")
  func cardFitsTheRoom() {
    for room: CGFloat in [120, 240, 300, 420, 600, 900] {
      for chrome: CGFloat in [72, 110, 160] {
        let card = PaletteLayout.card(room: room, chrome: chrome)
        #expect(card.top + chrome + card.rows <= room || card.rows == .zero)
        #expect(card.rows >= .zero)
        #expect(card.top >= .zero)
      }
    }
  }

  @Test("with room to spare the card's rows take their most, a third of what is left above it, never under the least")
  func cardWithRoom() {
    let card = PaletteLayout.card(room: 1_000, chrome: 110)
    #expect(card.rows == PaletteLayout.cardRows)
    #expect(card.top >= PaletteLayout.leastTop)
    #expect(card.top + 110 + card.rows <= 1_000)
  }

  @Test("in a short room the rows give way before the gap above, which keeps its least while there is room for it")
  func cardInAShortRoom() {
    let card = PaletteLayout.card(room: 240, chrome: 110)
    #expect(card.top == PaletteLayout.leastTop)
    #expect(card.rows == 240 - 110 - PaletteLayout.leastTop)
  }
}
