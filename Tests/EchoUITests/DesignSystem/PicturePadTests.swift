import CoreGraphics
import Testing

@testable import EchoUI

struct PicturePadTests {
  // A 14-inch MacBook Pro's display, in pixels.
  private let display = CGSize(width: 3024, height: 1964)

  @Test("an iPad or the open Duo held sideways, with no deck under the picture, has the picture as its pad")
  func sideways() {
    for room in [CGSize(width: 1180, height: 820), CGSize(width: 951, height: 669), CGSize(width: 1376, height: 960)] {
      let picture = PictureFit.frame(display: display, in: room, top: true)
      let deck = DeckRule.frame(in: room, picture: picture)
      #expect(deck == nil)
      #expect(PicturePad.holds(room: room, deck: deck))
    }
  }

  @Test("an upright room never has the picture as its pad, with a deck under it or without one")
  func upright() {
    let room = CGSize(width: 820, height: 1180)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    #expect(DeckRule.frame(in: room, picture: picture) != nil)
    #expect(!PicturePad.holds(room: room, deck: DeckRule.frame(in: room, picture: picture)))
    #expect(!PicturePad.holds(room: room, deck: nil))
    #expect(!PicturePad.holds(room: CGSize(width: 900, height: 900), deck: nil))
  }

  @Test("a room held sideways with a deck under the picture keeps the deck as its pad")
  func sidewaysDeck() {
    let room = CGSize(width: 1376, height: 960)
    let wide = CGSize(width: 3840, height: 1080)
    let picture = PictureFit.frame(display: wide, in: room, top: true)
    let deck = DeckRule.frame(in: room, picture: picture)
    #expect(deck != nil)
    #expect(!PicturePad.holds(room: room, deck: deck))
  }
}
