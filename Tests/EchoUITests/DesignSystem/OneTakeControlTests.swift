import CoreGraphics
import Testing

@testable import EchoUI

struct OneTakeControlTests {
  // The picture's room on an upright phone, an upright iPad, a window one column wide, an iPad in landscape, and a
  // phone held sideways, which has no room for a pad.
  private static let rooms = [
    CGSize(width: 386, height: 716),
    CGSize(width: 804, height: 1096),
    CGSize(width: 418, height: 573),
    CGSize(width: 1164, height: 736),
    CGSize(width: 830, height: 330),
  ]
  // At Fit, and zoomed past it: just past, half again, and deep.
  private static let zooms: [CGFloat?] = [nil, 1, 1.5, 4]
  // The keys row's place: hidden, and as tall as the row or the bar in it.
  private static let rows: [CGFloat?] = [nil, 48]

  @Test(
    "while watching, Take Control stands in one place, and the card draws the pad where the room's one answer has it",
    arguments: PictureRoomTests.displays,
    rooms
  )
  func exactlyOne(display: CGSize, whole: CGSize) {
    for zoom in Self.zooms {
      for row in Self.rows {
        let room = PictureRoom(whole: whole, row: row, deck: true)
        let watched = picture(display: display, zoom: zoom)
        let deck = room.hasDeck(display: watched.roomShape ?? .zero)
        let slot = KeySlotRule.slot(
          keys: row != nil,
          watching: true,
          underBar: true,
          keyboardUp: false,
          deck: deck
        )
        let drawn = DeckRule.drawn(
          stands(in: room.fitting, display: display, zoom: zoom),
          picture: PictureFit.frame(display: display, in: room.fitting, top: true),
          in: room.fitting,
          watched: slot.watchedPad
        )
        #expect((drawn != nil) == deck)
        #expect(slot.take == (deck && row == nil ? .deck : .slot))
        #expect(slot.stands == (slot.take == .slot))
      }
    }
  }

  @Test(
    "the room's answer agrees with where the card's pad stands, at Fit and zoomed past it alike",
    arguments: PictureRoomTests.displays,
    rooms
  )
  func agreesWithThePad(display: CGSize, whole: CGSize) {
    for zoom in Self.zooms {
      let room = PictureRoom(whole: whole, row: 48, deck: true)
      let watched = picture(display: display, zoom: zoom)
      let takes = room.hasDeck(display: watched.roomShape ?? .zero)
      #expect(takes == (stands(in: room.fitting, display: display, zoom: zoom) != nil))
    }
  }

  @Test("zoomed past Fit the room is laid out by the shape it had at Fit, as the picture's own shape is unknown there")
  func zoomedShape() {
    let display = CGSize(width: 3024, height: 1964)
    let watched = picture(display: display, zoom: 1.5)
    #expect(watched.shape == nil)
    #expect(watched.roomShape == display)
  }

  private let room = CGSize(width: 386, height: 700)
  private let pad = CGRect(x: 0, y: 300, width: 386, height: 400)
  private let pictureFrame = CGRect(x: 0, y: 0, width: 386, height: 250)

  @Test("while watching, no pad is drawn where the room's answer has none, even where the card would stand one")
  func noPadWithTheBar() {
    #expect(DeckRule.drawn(pad, picture: pictureFrame, in: room, watched: false) == nil)
  }

  @Test("while watching, a pad the room's answer has is drawn under the picture even before the card has one")
  func padWithTheTake() throws {
    let picture = CGRect(x: 10, y: 0, width: 366, height: 250)
    let drawn = try #require(DeckRule.drawn(nil, picture: picture, in: room, watched: true))
    #expect(drawn.minY == picture.maxY + PictureRoom.gap)
    #expect(drawn.minX == picture.minX)
    #expect(drawn.width == picture.width)
    #expect(drawn.maxY == room.height)
  }

  @Test("while controlling, the pad is drawn where it stands")
  func controlling() {
    #expect(DeckRule.drawn(pad, picture: pictureFrame, in: room, watched: nil) == pad)
    #expect(DeckRule.drawn(nil, picture: pictureFrame, in: room, watched: nil) == nil)
  }

  // The picture's state while watching, as the window hands it over: the shape at Fit, and past it none but the zoom's.
  private func picture(display: CGSize, zoom: CGFloat?) -> MobilePictureState {
    var state = MobilePictureState(shape: zoom == nil ? display : nil, chrome: PreviewStates.controlling)
    state.trackpadRoom = true
    state.zoomedPad = zoom.map { ZoomedPad(display: display, zoom: $0) }
    return state
  }

  // Where the card's pad stands: under the picture at Fit, and past it as the zoom leaves it.
  private func stands(in room: CGSize, display: CGSize, zoom: CGFloat?) -> CGRect? {
    guard let zoom else {
      return DeckRule.frame(in: room, picture: PictureFit.frame(display: display, in: room, top: true))
    }
    return PadRoom.split(in: room, display: display, zoom: zoom)?.pad
  }
}
