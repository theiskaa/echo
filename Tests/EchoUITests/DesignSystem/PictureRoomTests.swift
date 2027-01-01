import CoreGraphics
import Testing

@testable import EchoUI

struct PictureRoomTests {
  // A Mac's screen at 16:9, at 16:10, a MacBook's, at 4:3, and one turned upright.
  static let displays = [
    CGSize(width: 2560, height: 1440),
    CGSize(width: 2560, height: 1600),
    CGSize(width: 3024, height: 1964),
    CGSize(width: 2048, height: 1536),
    CGSize(width: 1440, height: 2560),
  ]
  // The picture's room on an iPad in landscape, on one upright, in a window one column wide, and on a phone.
  private static let rooms = [
    CGSize(width: 1164, height: 736),
    CGSize(width: 804, height: 1096),
    CGSize(width: 418, height: 573),
    CGSize(width: 386, height: 716),
  ]
  private let whole = CGSize(width: 1164, height: 736)
  private let row: CGFloat = 48

  @Test(
    "with the keys row shown the picture stands whole between the room's top and the row's, in the display's shape",
    arguments: displays,
    rooms
  )
  func aboveTheRow(display: CGSize, whole: CGSize) {
    let room = PictureRoom(whole: whole, row: row)
    let frame = PictureFit.frame(display: display, in: room.fitting)
    let shape = display.width / display.height
    #expect(frame.minY >= 0)
    #expect(frame.maxY <= whole.height - row - PictureRoom.gap)
    #expect(frame.minX >= 0)
    #expect(frame.maxX <= whole.width)
    #expect(abs(frame.width - frame.height * shape) <= (1 + shape) / 2)
    #expect(frame.width == room.fitting.width || frame.height == room.fitting.height)
  }

  @Test(
    "with the keys row hidden the picture has the whole room, and fits as it does there",
    arguments: displays,
    rooms
  )
  func wholeRoom(display: CGSize, whole: CGSize) {
    let fitted = PictureFit.frame(display: display, in: PictureRoom(whole: whole).fitting)
    #expect(fitted == PictureFit.frame(display: display, in: whole))
  }

  @Test("the keys row alone covers nothing of the fitting room, so nothing lifts")
  func rowAloneCoversNothing() {
    #expect(PictureRoom(whole: whole, row: row).cover == nil)
    #expect(PictureRoom(whole: whole).cover == nil)
  }

  @Test("a keyboard takes none of the room, and its top, or the row's on it, is what the lift reckons with")
  func keyboard() {
    let alone = PictureRoom(whole: whole, keyboard: 300)
    #expect(alone.fitting == whole)
    #expect(alone.cover == 436)
    let withRow = PictureRoom(whole: whole, row: row, keyboard: 300)
    #expect(withRow.fitting == PictureRoom(whole: whole, row: row).fitting)
    #expect(withRow.cover == 388)
  }

  @Test("a row that stands on one line over a keyboard and on two without it changes nothing of the picture's fit")
  func rowShorterOverAKeyboard() {
    let resting = PictureRoom(whole: whole, row: row * 2, rowAtRest: row * 2)
    let typing = PictureRoom(whole: whole, row: row, rowAtRest: row * 2, keyboard: 300)
    #expect(typing.fitting == resting.fitting)
    #expect(typing.cover == PictureRoom(whole: whole, row: row, keyboard: 300).cover)
    #expect(PictureRoom(whole: whole, rowAtRest: row * 2).fitting == whole)
  }

  @Test("beside the rail a keyboard and the row it brings take none of the room, so they never move the picture")
  func rowBesideRail() {
    let typing = PictureRoom(whole: whole, row: row, keyboard: 300, rail: .leading)
    #expect(typing.fitting == PictureRoom(whole: whole, rail: .leading).fitting)
    #expect(typing.cover == whole.height - 348)
  }

  @Test("the room's foot reaches up by the row and the keyboard under it")
  func foot() {
    #expect(PictureRoom(whole: whole).foot == .zero)
    #expect(PictureRoom(whole: whole, row: row).foot == 48)
    #expect(PictureRoom(whole: whole, row: row, keyboard: 300).foot == 348)
  }

  @Test("the strip of typed text takes none of the picture's room, but the lift and the pad keep clear of it")
  func strip() {
    let room = PictureRoom(whole: whole, row: row, keyboard: 300, strip: 60)
    #expect(room.fitting == PictureRoom(whole: whole, row: row).fitting)
    #expect(room.cover == 328)
    #expect(room.foot == 408)
    #expect(PictureRoom(whole: whole, row: row, strip: 60).cover == 628)
    #expect(PictureRoom(whole: whole, strip: 60).cover == 676)
  }

  @Test("beside the rail the pad's corner stands over the strip of typed text, and else at the picture's foot")
  func cornerOverTheStrip() {
    let pad = CGRect(origin: .zero, size: whole)
    var room = PictureRoom(whole: whole, rail: .leading)
    #expect(room.overStrip(pad) == pad)
    room.strip = 60
    let typed = PadPlaces(pad: room.overStrip(pad), leftHanded: false)
    #expect(typed.corner.maxY == whole.height - 60)
    room.rail = nil
    #expect(room.overStrip(pad) == pad)
  }

  @Test("a room no taller than the row leaves the picture no room, never less")
  func shortRoom() {
    let room = PictureRoom(whole: CGSize(width: 400, height: 40), row: row, keyboard: 300)
    #expect(room.fitting == CGSize(width: 400, height: 0))
    #expect(room.cover == .zero)
  }

  // A Mac's screen at 16:10, and the picture's room on an upright iPad.
  private let wide = CGSize(width: 2560, height: 1600)
  private let upright = CGSize(width: 804, height: 1096)
  // A room as wide whose picture leaves a margin and no place for a deck, and such rooms in windows and on a phone.
  private let snug = CGSize(width: 804, height: 664)
  private static let snugRooms = [
    CGSize(width: 804, height: 680), CGSize(width: 418, height: 400), CGSize(width: 386, height: 380),
  ]
  // The strip of typed text over the row, a line of it and the lift under it.
  private let stripRoom: CGFloat = 50

  // Where the keys row's top stands in the room, risen as the room says.
  private func rowTop(_ room: PictureRoom, display: CGSize) -> CGFloat {
    room.whole.height - room.keyboard - room.rowRise(display: display) - row
  }

  @Test("a picture with a deck under it stands at the top, and the row stays at the room's foot")
  func deckAtTop() {
    let room = PictureRoom(whole: upright, row: row, deck: true)
    #expect(room.standsAtTop(display: wide))
    #expect(room.fitted(display: wide) == PictureFit.frame(display: wide, in: room.fitting, top: true))
    #expect(room.rowRise(display: wide) == .zero)
  }

  @Test("a picture with nothing under it centres with its row, the two one block a gap apart")
  func centresWithRow() {
    let room = PictureRoom(whole: snug, row: row)
    let frame = room.fitted(display: wide)
    let top = rowTop(room, display: wide)
    #expect(!room.standsAtTop(display: wide))
    #expect(frame.width == snug.width)
    #expect(top - frame.maxY == PictureRoom.gap)
    #expect(abs(frame.minY - (snug.height - top - row)) <= 1)
    #expect(frame.minY > .zero)
  }

  @Test(
    "the strip of typed text over the row moves nothing of the picture: it stands a gap under it, the row under it",
    arguments: snugRooms
  )
  func stripMovesNothing(whole: CGSize) {
    let room = PictureRoom(whole: whole, row: row, strip: stripRoom)
    let alone = PictureRoom(whole: whole, row: row)
    let roomy = Self.displays.filter { alone.fitted(display: $0).minY >= stripRoom }
    #expect(!roomy.isEmpty)
    for display in roomy {
      let frame = room.fitted(display: display)
      #expect(frame == alone.fitted(display: display))
      #expect(rowTop(room, display: display) - stripRoom - frame.maxY == PictureRoom.gap)
    }
  }

  @Test(
    "with no keys row the strip of typed text moves nothing of the picture, standing a gap under it",
    arguments: snugRooms
  )
  func loneStripMovesNothing(whole: CGSize) {
    let room = PictureRoom(whole: whole, strip: stripRoom)
    let alone = PictureRoom(whole: whole)
    let roomy = Self.displays.filter { alone.fitted(display: $0).minY >= stripRoom }
    #expect(!roomy.isEmpty)
    for display in roomy {
      let frame = room.fitted(display: display)
      // The strip's top, standing its lift above where it rests at the room's foot, risen as the room says.
      let stripTop = whole.height - room.rowRise(display: display) - stripRoom
      #expect(frame == alone.fitted(display: display))
      #expect(stripTop - frame.maxY == PictureRoom.gap)
    }
  }

  @Test("on a hardware keyboard's bar with no keys row the strip stands a gap under the picture and moves none of it")
  func loneStripOverAKeyboard() {
    let keyboard: CGFloat = 40
    let room = PictureRoom(whole: snug, keyboard: keyboard, strip: stripRoom)
    let frame = room.fitted(display: wide)
    let stripTop = snug.height - keyboard - room.rowRise(display: wide) - stripRoom
    #expect(!room.standsAtTop(display: wide))
    let alone = PictureRoom(whole: snug, keyboard: keyboard)
    #expect(frame == alone.fitted(display: wide))
    #expect(stripTop - frame.maxY == PictureRoom.gap)
  }

  @Test("where the margin under the picture is short of the strip, the row stays at the foot and the picture stays put")
  func stripWithoutRoom() {
    let display = CGSize(width: 2560, height: 1440)
    let room = PictureRoom(whole: whole, row: row, strip: stripRoom)
    let alone = PictureRoom(whole: whole, row: row)
    #expect(!room.standsAtTop(display: display))
    #expect(alone.fitted(display: display).minY < stripRoom)
    #expect(room.fitted(display: display) == alone.fitted(display: display))
    #expect(room.rowRise(display: display) == .zero)
    #expect(room.cover == whole.height - row - stripRoom)
  }

  @Test("the pad under the picture ends a gap above the strip of typed text over the row")
  func deckAboveTheStrip() throws {
    let room = PictureRoom(whole: upright, row: row, strip: stripRoom, deck: true)
    let picture = room.fitted(display: wide)
    let deck = try #require(DeckRule.frame(in: room.fitting, picture: picture, cover: room.cover))
    #expect(room.standsAtTop(display: wide))
    #expect(deck.minY - picture.maxY == PictureRoom.gap)
    #expect(rowTop(room, display: wide) - stripRoom - deck.maxY == PictureRoom.gap)
  }

  @Test("with the row hidden a picture with nothing under it centres alone")
  func centresAlone() {
    let room = PictureRoom(whole: snug)
    let frame = room.fitted(display: wide)
    #expect(abs(frame.midY - snug.height / 2) <= 1)
    #expect(room.rowRise(display: wide) == .zero)
  }

  @Test(
    "the picture stands at the top wherever a pad would have room, drawn or not, and only there",
    arguments: displays,
    rooms
  )
  func deckOnlyWithRoom(display: CGSize, whole: CGSize) {
    for deck in [false, true] {
      let room = PictureRoom(whole: whole, row: row, deck: deck)
      let top = PictureFit.frame(display: display, in: room.fitting, top: true)
      let hasDeck = DeckRule.frame(in: room.fitting, picture: top) != nil
      #expect(room.standsAtTop(display: display) == hasDeck)
    }
  }

  @Test("beside the rail the picture stands at the top, with or without a deck")
  func besideRail() {
    for deck in [false, true] {
      let room = PictureRoom(whole: upright, rail: .leading, deck: deck)
      #expect(room.standsAtTop(display: wide))
      #expect(room.fitted(display: wide).minY == .zero)
    }
  }

  @Test("on a hardware keyboard's bar the block centres in the room above, and stands at the top where it doesn't fit")
  func keyboardUp() {
    let bar = PictureRoom(whole: snug, row: row, keyboard: 60)
    let frame = bar.fitted(display: wide)
    let top = rowTop(bar, display: wide)
    #expect(top - frame.maxY == PictureRoom.gap)
    #expect(abs(frame.minY - (snug.height - bar.keyboard - top - row)) <= 1)
    let phone = PictureRoom(whole: CGSize(width: 386, height: 500), row: row, keyboard: 300)
    #expect(phone.standsAtTop(display: wide))
    #expect(phone.fitted(display: wide).minY == .zero)
    #expect(phone.rowRise(display: wide) == .zero)
  }

  @Test("before the display's shape is known the picture has the fitting room and the row stays at its foot")
  func unknownShape() {
    let room = PictureRoom(whole: upright, row: row)
    #expect(room.fitted(display: .zero) == CGRect(origin: .zero, size: room.fitting))
    #expect(room.rowRise(display: .zero) == .zero)
  }

  @Test("a card's room is the room above the row, and says the whole room it is part of")
  func cardRoom() {
    let room = PictureRoom(whole: upright, row: row, deck: true)
    #expect(room.card(room.fitting).whole == upright)
    #expect(room.card(room.fitting).deck)
  }
}
