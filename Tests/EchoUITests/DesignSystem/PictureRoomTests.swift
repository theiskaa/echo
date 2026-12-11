import CoreGraphics
import Testing

@testable import EchoUI

struct PictureRoomTests {
  // A Mac's screen at 16:9, at 16:10, a MacBook's, at 4:3, and one turned upright.
  private static let displays = [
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
    #expect(PictureRoom(whole: CGSize(width: 1164, height: 736), row: row).cover == nil)
    #expect(PictureRoom(whole: CGSize(width: 1164, height: 736)).cover == nil)
  }

  @Test("a keyboard takes none of the room, and its top, or the row's on it, is what the lift reckons with")
  func keyboard() {
    let whole = CGSize(width: 1164, height: 736)
    let alone = PictureRoom(whole: whole, keyboard: 300)
    #expect(alone.fitting == whole)
    #expect(alone.cover == 436)
    let withRow = PictureRoom(whole: whole, row: row, keyboard: 300)
    #expect(withRow.fitting == PictureRoom(whole: whole, row: row).fitting)
    #expect(withRow.cover == 388)
  }

  @Test("at 100% the picture scrolls clear of the row and the keyboard under it")
  func foot() {
    let whole = CGSize(width: 1164, height: 736)
    #expect(PictureRoom(whole: whole).foot == .zero)
    #expect(PictureRoom(whole: whole, row: row).foot == 48)
    #expect(PictureRoom(whole: whole, row: row, keyboard: 300).foot == 348)
  }

  @Test("the strip of typed text takes none of the picture's room, but the lift and 100% keep clear of it")
  func strip() {
    let whole = CGSize(width: 1164, height: 736)
    let room = PictureRoom(whole: whole, row: row, keyboard: 300, strip: 60)
    #expect(room.fitting == PictureRoom(whole: whole, row: row).fitting)
    #expect(room.cover == 328)
    #expect(room.foot == 408)
    #expect(PictureRoom(whole: whole, row: row, strip: 60).cover == nil)
  }

  @Test("a room no taller than the row leaves the picture no room, never less")
  func shortRoom() {
    let room = PictureRoom(whole: CGSize(width: 400, height: 40), row: row, keyboard: 300)
    #expect(room.fitting == CGSize(width: 400, height: 0))
    #expect(room.cover == .zero)
  }
}
