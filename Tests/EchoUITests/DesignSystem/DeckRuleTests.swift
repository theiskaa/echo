import CoreGraphics
import Testing

@testable import EchoUI

struct DeckRuleTests {
  // A 14-inch MacBook Pro's display, in pixels.
  private let display = CGSize(width: 3024, height: 1964)

  @Test("an upright phone has a deck under the picture, as wide as the room and down to its foot")
  func uprightPhone() throws {
    let room = CGSize(width: 386, height: 700)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    let deck = try #require(DeckRule.frame(in: room, picture: picture))
    #expect(deck.minY == picture.maxY + PictureRoom.gap)
    #expect(deck.width == room.width)
    #expect(deck.maxY == room.height)
  }

  @Test("a phone held sideways has none")
  func sidewaysPhone() {
    let room = CGSize(width: 830, height: 330)
    #expect(DeckRule.frame(in: room, picture: PictureFit.frame(display: display, in: room, top: true)) == nil)
  }

  @Test("an iPad window upright with room to spare has one, and sideways none")
  func iPad() {
    let upright = CGSize(width: 818, height: 1080)
    let sideways = CGSize(width: 1164, height: 740)
    #expect(DeckRule.frame(in: upright, picture: PictureFit.frame(display: display, in: upright, top: true)) != nil)
    #expect(DeckRule.frame(in: sideways, picture: PictureFit.frame(display: display, in: sideways, top: true)) == nil)
  }

  @Test("a picture zoomed past Fit, which has the whole room, has none")
  func zoomed() {
    let room = CGSize(width: 386, height: 700)
    #expect(DeckRule.frame(in: room, picture: CGRect(origin: .zero, size: room)) == nil)
  }

  @Test("in any room the deck never covers the picture and is never shorter than a thumb's stroke")
  func neverOverThePicture() {
    for width in stride(from: 300 as CGFloat, through: 1400, by: 100) {
      for height in stride(from: 300 as CGFloat, through: 1400, by: 100) {
        for shape in [display, CGSize(width: 1440, height: 2560), CGSize(width: 3440, height: 1440)] {
          let room = CGSize(width: width, height: height)
          let picture = PictureFit.frame(display: shape, in: room, top: true)
          if let deck = DeckRule.frame(in: room, picture: picture) {
            #expect(!deck.intersects(picture))
            #expect(deck.height >= TouchLayout.deck)
            #expect(deck.maxY <= room.height)
          }
        }
      }
    }
  }
}
