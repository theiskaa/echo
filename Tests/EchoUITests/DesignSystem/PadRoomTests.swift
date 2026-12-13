import CoreGraphics
import Testing

@testable import EchoUI

struct PadRoomTests {
  // An upright phone's room above the keys row, and a Mac's wide display.
  private let phone = CGSize(width: 386, height: 640)
  private let display = CGSize(width: 1512, height: 982)
  // An upright iPad's room above the keys row.
  private let tablet = CGSize(width: 788, height: 1040)

  @Test("at Fit the pad is the one the room draws under the fitted picture, and the picture's room ends above it")
  func atFit() throws {
    let fitted = PictureFit.frame(display: display, in: phone, top: true)
    let deck = try #require(DeckRule.frame(in: phone, picture: fitted))
    let split = try #require(PadRoom.split(in: phone, display: display, zoom: 1))
    #expect(split.pad == deck)
    #expect(split.picture == CGRect(x: 0, y: 0, width: phone.width, height: fitted.maxY))
  }

  @Test("just past Fit the pad gives up only what the picture grew by, so nothing jumps as a pinch passes Fit")
  func justPast() throws {
    let fitted = PictureFit.frame(display: display, in: phone, top: true)
    let atFit = try #require(PadRoom.split(in: phone, display: display, zoom: 1)?.pad)
    let past = try #require(PadRoom.split(in: phone, display: display, zoom: 1.01))
    let pad = try #require(past.pad)
    #expect(abs(past.picture.height - (fitted.maxY + fitted.height * 0.01)) < 0.001)
    #expect(abs(atFit.height - pad.height - fitted.height * 0.01) < 0.001)
    #expect(pad.maxY == atFit.maxY)
    #expect(pad.minY == past.picture.maxY + PictureRoom.gap)
  }

  @Test("as a pinch grows the picture the pad only ever shrinks, and never by more than the picture grew")
  func tracks() throws {
    let fitted = PictureFit.frame(display: display, in: phone, top: true)
    var last = try #require(PadRoom.split(in: phone, display: display, zoom: 1)?.pad?.height)
    for step in 1...400 {
      let zoom = 1 + CGFloat(step) / 100
      let pad = try #require(PadRoom.split(in: phone, display: display, zoom: zoom)?.pad)
      #expect(pad.height <= last)
      #expect(last - pad.height <= fitted.height / 100 + 0.001)
      last = pad.height
    }
  }

  @Test("zoomed deep, the pad stays at its least height and the picture has the room above it")
  func deep() throws {
    let split = try #require(PadRoom.split(in: phone, display: display, zoom: 4))
    let pad = try #require(split.pad)
    #expect(pad.height == TouchLayout.padLeast)
    #expect(pad.maxY == phone.height)
    #expect(split.picture.height == phone.height - PictureRoom.gap - TouchLayout.padLeast)
  }

  @Test("with a keyboard up the pad ends above it, shrinking past its least before the picture gives up its Fit room")
  func keyboard() throws {
    let fitted = PictureFit.frame(display: display, in: phone, top: true)
    // A keyboard that leaves the pad less than its least under the picture at its Fit height.
    let cover = fitted.maxY + PictureRoom.gap * 2 + TouchLayout.padLeast / 2
    let split = try #require(PadRoom.split(in: phone, display: display, zoom: 4, cover: cover))
    let pad = try #require(split.pad)
    #expect(pad.maxY == cover - PictureRoom.gap)
    #expect(pad.height == TouchLayout.padLeast / 2)
    #expect(split.picture.height == fitted.maxY)
  }

  @Test("a keyboard that leaves less than a fingertip under the picture takes the pad away, and never runs over it")
  func keyboardTakesIt() throws {
    let fitted = PictureFit.frame(display: display, in: phone, top: true)
    let split = try #require(PadRoom.split(in: phone, display: display, zoom: 2, cover: fitted.maxY + 40))
    #expect(split.pad == nil)
  }

  @Test("on an iPad's wide pad its least height is a larger one, for the larger corner and strip")
  func iPad() throws {
    let split = try #require(PadRoom.split(in: tablet, display: display, zoom: 6))
    let pad = try #require(split.pad)
    #expect(pad.width >= TouchLayout.padWide)
    #expect(pad.height == TouchLayout.padLeastWide)
    #expect(TouchLayout.padLeastWide > TouchLayout.padLeast)
  }

  @Test("where no pad stands under the picture at Fit, as on a phone held sideways, none stands past it")
  func sideways() {
    #expect(PadRoom.split(in: CGSize(width: 800, height: 340), display: display, zoom: 2) == nil)
  }
}
