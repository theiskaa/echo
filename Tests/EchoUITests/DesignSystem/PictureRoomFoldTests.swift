import SwiftUI
import Testing

@testable import EchoUI

@Suite("The picture's room with a fold across it")
struct PictureRoomFoldTests {
  // A room as a Duo's open upright gives, 653 points wide, its fold 40 points deep across the middle.
  private let whole = CGSize(width: 653, height: 860)
  private let fold: ClosedRange<CGFloat> = 391...431
  private let display = CGSize(width: 1600, height: 1000)
  private let row: CGFloat = 48

  @Test("the picture stops 8 points above the fold, the row starts 8 points under it and the pad 8 under the row")
  func apart() throws {
    let room = PictureRoom(whole: whole, row: row, deck: true, fold: fold)
    let picture = room.fitted(display: display)
    #expect(picture.minY == .zero)
    #expect(picture.maxY == 383)
    #expect(room.rowTop == 439)
    #expect(whole.height - room.rowRise(display: display) - row == 439)
    let pad = try #require(room.deckAtFit(display: display))
    #expect(pad == CGRect(x: 0, y: 495, width: 653, height: 365))
  }

  @Test("a tall Mac's picture stands past a fold down the room, where it fits, and a wide one's stays in the middle")
  func pastFoldDown() {
    let wide = CGSize(width: 935, height: 560)
    let tall = CGSize(width: 900, height: 1600)
    let flat = PictureRoom(whole: wide, row: row)
    let folded = PictureRoom(whole: wide, row: row, foldDown: 447.5...487.5)
    let picture = folded.fitted(display: tall)
    #expect(picture.size == flat.fitted(display: tall).size)
    #expect(picture.minY == flat.fitted(display: tall).minY)
    #expect(picture.minX >= 487.5)
    #expect(abs(picture.midX - (487.5 + 935) / 2) <= 1)
    #expect(picture.minX.rounded() == picture.minX)
    #expect(abs(folded.lead(display: tall) * (935 - picture.width) - picture.minX) < 0.01)
    #expect(folded.lead(display: display) == 0.5)
    #expect(flat.lead(display: tall) == 0.5)
    #expect(folded.fitted(display: display) == flat.fitted(display: display))
  }

  @Test("the keys row changes neither the picture nor its room under a fold, and with it away the pad starts there")
  func rowAway() throws {
    let with = PictureRoom(whole: whole, row: row, deck: true, fold: fold)
    let without = PictureRoom(whole: whole, deck: true, fold: fold)
    #expect(with.fitting == whole)
    #expect(with.fitted(display: display) == without.fitted(display: display))
    #expect(without.rowTop == nil)
    #expect(try #require(without.deckAtFit(display: display)).minY == 439)
  }

  @Test("a keyboard or the strip takes the row down to the room's foot, and moves nothing of the picture")
  func covered() throws {
    let rest = PictureRoom(whole: whole, row: row, deck: true, fold: fold)
    let typing = PictureRoom(whole: whole, row: row, keyboard: 260, deck: true, fold: fold)
    let strip = PictureRoom(whole: whole, row: row, strip: 60, deck: true, fold: fold)
    #expect(typing.rowTop == nil)
    #expect(strip.rowTop == nil)
    #expect(typing.rowRise(display: display) == .zero)
    #expect(typing.fitted(display: display) == rest.fitted(display: display))
    let picture = typing.fitted(display: display)
    let pad = DeckRule.frame(in: typing.fitting, picture: picture, cover: typing.cover, halves: typing.halves)
    #expect(pad == CGRect(x: 0, y: 439, width: 653, height: 860 - 260 - 48 - 8 - 439))
  }

  @Test("what opens over a row under the fold clears the fold, and nothing is kept clear where the row is elsewhere")
  func crease() {
    #expect(PictureRoom(whole: whole, row: row, fold: fold).crease == 48)
    #expect(PictureRoom(whole: whole, row: row, keyboard: 180, fold: fold).crease == .zero)
    #expect(PictureRoom(whole: whole, row: row, keyboard: 360, fold: fold).crease == 61)
    #expect(PictureRoom(whole: whole, row: row).crease == .zero)
  }

  @Test("on a keyboard that leaves the row no room under a fold it stands over the fold, and on a lower one on that")
  func overFold() {
    #expect(PictureRoom.reach(420, under: 48, in: 860, clear: fold) == 477)
    #expect(PictureRoom.reach(260, under: 48, in: 860, clear: fold) == 260)
    #expect(PictureRoom.reach(360, under: 48 + 66, in: 860, clear: fold) == 477)
    #expect(PictureRoom.reach(0, under: 48, in: 860, clear: fold) == .zero)
    #expect(PictureRoom.reach(420, under: 48, in: 860, clear: nil) == 420)
  }

  @Test("the row standing under the fold takes nothing of the room's foot")
  func foot() {
    #expect(PictureRoom(whole: whole, row: row, fold: fold).foot == .zero)
    #expect(PictureRoom(whole: whole, row: row, keyboard: 260, fold: fold).foot == 308)
  }

  @Test(
    "a zoom past Fit grows the picture no further than the fold, and moves nothing of the pad",
    arguments: [1, 2, 8]
  )
  func zoomed(zoom: CGFloat) throws {
    let room = PictureRoom(whole: whole, row: row, deck: true, fold: fold)
    let wide = CGSize(width: 2560, height: 1080)
    let split = try #require(PadRoom.split(in: whole, display: wide, zoom: zoom, halves: room.halves))
    #expect(split.picture.width == whole.width)
    #expect(split.picture.maxY == min(383, room.fitted(display: wide).height * zoom))
    #expect(split.pad == room.deckAtFit(display: wide))
  }

  @Test("the picture's card has the picture above the fold and the pad below the row, watching and controlling")
  func card() {
    let room = PictureRoom(whole: whole, row: row, deck: true, fold: fold)
    let split = CardSplit.card(room.fitting, room: room, besideRail: false, state: nil)
    #expect(split.picture.maxY == 383)
    #expect(split.pad?.minY == 495)
    #expect(split.drawnPad(in: whole, lift: .zero, watched: true) == split.pad)
  }

  @Test("past Fit with no pad the picture has all of the half above the fold, and none under it")
  func pastFit() throws {
    let room = PictureRoom(whole: whole, row: row, fold: fold)
    var state = try #require(PreviewStates.mobilePictures.first).state
    state.chrome.scale = .actual
    state.zoomedPad = nil
    let split = CardSplit.card(room.fitting, room: room, besideRail: false, state: state)
    #expect(split.picture == CGRect(x: 0, y: 0, width: 653, height: 383))
  }

  @Test("while watching with a keyboard that leaves the pad no room, the pad drawn still starts under the fold")
  func watchedPad() {
    let room = PictureRoom(whole: whole, row: row, keyboard: 340, deck: true, fold: fold)
    let split = CardSplit.card(room.fitting, room: room, besideRail: false, state: nil)
    #expect(split.pad == nil)
    #expect(split.drawnPad(in: whole, lift: .zero, watched: true)?.minY == 439)
  }

  @Test("beside the rail, or where a half is too short for a trackpad, the room lays out as with no fold")
  func noHalves() {
    let small = PictureRoom(whole: CGSize(width: 653, height: 590), row: row, fold: fold)
    let high = PictureRoom(whole: whole, row: row, fold: 120...160)
    let rail = PictureRoom(whole: whole, row: row, rail: .leading, fold: fold)
    for room in [small, high, rail] {
      #expect(room.halves == nil)
      #expect(room.rowTop == nil)
      var flat = room
      flat.fold = nil
      #expect(room.fitted(display: display) == flat.fitted(display: display))
      #expect(room.fitting == flat.fitting)
    }
  }

  @Test("only a fold between the room's top and foot runs across it, not one down it or above it")
  func foldAcrossTheRoom() {
    let across = CGRect(x: -8, y: 391, width: 669, height: 40)
    let down = CGRect(x: 300, y: 0, width: 40, height: 860)
    let outside = CGRect(x: -8, y: -60, width: 669, height: 40)
    #expect(PictureRoom.fold([down, outside, across], height: 860) == 391...431)
    #expect(PictureRoom.fold([down, outside], height: 860) == nil)
  }
}
