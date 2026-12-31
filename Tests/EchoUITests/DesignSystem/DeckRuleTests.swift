import CoreGraphics
import Testing

@testable import EchoUI

struct DeckRuleTests {
  // A 14-inch MacBook Pro's display, in pixels.
  private let display = CGSize(width: 3024, height: 1964)

  @Test("an upright phone has a pad under the picture, its sides on the picture's sides, down to the room's foot")
  func uprightPhone() throws {
    let room = CGSize(width: 386, height: 700)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    let deck = try #require(DeckRule.frame(in: room, picture: picture))
    #expect(deck.minY == picture.maxY + PictureRoom.gap)
    #expect(deck.minX == picture.minX)
    #expect(deck.maxX == picture.maxX)
    #expect(deck.maxY == room.height)
  }

  @Test("under a picture narrower than its room, the pad is as narrow as the picture and stands under it")
  func narrowPicture() throws {
    let room = CGSize(width: 386, height: 700)
    let shape = CGSize(width: 1000, height: 1200)
    let narrow = PictureFit.frame(display: shape, in: CGSize(width: 386, height: 400), top: true)
    let deck = try #require(DeckRule.frame(in: room, picture: narrow))
    #expect(narrow.width < room.width)
    #expect(deck.minX == narrow.minX)
    #expect(deck.width == narrow.width)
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

  @Test("a picture zoomed past Fit, which has all the room, has none")
  func zoomed() {
    let room = CGSize(width: 386, height: 700)
    #expect(DeckRule.frame(in: room, picture: CGRect(origin: .zero, size: room)) == nil)
  }

  @Test("with a keyboard up the deck ends above what stands on it and goes only where less than a fingertip shows")
  func keyboardUp() throws {
    let room = CGSize(width: 386, height: 700)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    let whole = try #require(DeckRule.frame(in: room, picture: picture))
    let cover = whole.minY + TouchLayout.contact + PictureRoom.gap
    let deck = try #require(DeckRule.frame(in: room, picture: picture, cover: cover))
    #expect(deck.minY == whole.minY)
    #expect(deck.maxY == cover - PictureRoom.gap)
    #expect(deck.height < TouchLayout.deck)
    #expect(DeckRule.frame(in: room, picture: picture, cover: cover - 1) == nil)
  }

  @Test("on an unfolded phone or an iPad a keyboard that leaves a thin band of the deck takes it away")
  func keyboardLeavesABand() throws {
    let room = CGSize(width: 648, height: 760)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    let whole = try #require(DeckRule.frame(in: room, picture: picture))
    for (left, stands) in [(44 as CGFloat, false), (99, false), (100, true)] {
      let cover = whole.minY + left + PictureRoom.gap
      #expect((DeckRule.frame(in: room, picture: picture, cover: cover) != nil) == stands)
      let zoomed = try #require(PadRoom.split(in: room, display: display, zoom: 2, cover: cover))
      #expect((zoomed.pad != nil) == stands)
    }
  }

  @Test("a keyboard never brings a deck to a room with none under its picture")
  func keyboardAddsNone() {
    let room = CGSize(width: 400, height: 380)
    let picture = PictureFit.frame(display: display, in: room, top: true)
    #expect(room.height - picture.maxY - PictureRoom.gap > TouchLayout.contact)
    #expect(DeckRule.frame(in: room, picture: picture) == nil)
    #expect(DeckRule.frame(in: room, picture: picture, cover: room.height - 1) == nil)
  }

  @Test("the deck never covers the picture or a keyboard, and is a thumb's stroke tall, or of use under a keyboard")
  func neverOverThePicture() {
    for width in stride(from: 300 as CGFloat, through: 1400, by: 100) {
      for height in stride(from: 300 as CGFloat, through: 1400, by: 100) {
        for shape in [display, CGSize(width: 1440, height: 2560), CGSize(width: 3440, height: 1440)] {
          for cover in [nil, height * 0.4, height * 0.7, height] {
            let room = CGSize(width: width, height: height)
            let picture = PictureFit.frame(display: shape, in: room, top: true)
            if let deck = DeckRule.frame(in: room, picture: picture, cover: cover) {
              #expect(!deck.intersects(picture))
              #expect(deck.height >= (cover == nil ? TouchLayout.deck : TouchLayout.padShortest(across: deck.width)))
              #expect(deck.maxY <= cover ?? room.height)
            }
          }
        }
      }
    }
  }
}
