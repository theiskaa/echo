import SwiftUI
import Testing

@testable import EchoUI

struct GroundCardPlaceTests {
  private let display = CGSize(width: 1600, height: 1000)
  private let row: CGFloat = 48
  // An iPad's room sideways and upright, with the standard row's cards centred in it.
  private let sideways = CGSize(width: 1164, height: 720)
  private let upright = CGSize(width: 804, height: 1080)

  private func keys(in width: CGFloat) -> ClosedRange<CGFloat> {
    (width - 472) / 2...(width + 472) / 2
  }

  private func place(
    _ whole: CGSize,
    keyboard: CGFloat = 0,
    rests: Bool = true,
    keys: ClosedRange<CGFloat>?,
    fold: ClosedRange<CGFloat>? = nil,
    laneEnd: CGFloat? = nil,
    at size: DynamicTypeSize = .large,
    key: CGFloat = KeyRowLayout.key
  ) -> GroundCardPlace? {
    let room = PictureRoom(whole: whole, row: row, keyboard: keyboard)
    return .place(
      in: room,
      display: display,
      rests: rests,
      keys: keys,
      fold: fold,
      laneEnd: laneEnd,
      at: size,
      key: key
    )
  }

  private func picture(in whole: CGSize) -> CGRect {
    let room = PictureRoom(whole: whole, row: row)
    return room.fitted(display: display)
  }

  @Test("on a wide page the card is in the keys' line, a card's gap after them, and ends where the picture does")
  func beside() throws {
    let place = try #require(place(sideways, keys: keys(in: sideways.width)))
    let picture = picture(in: sideways)
    #expect(place.inLine)
    #expect(place.frame.minX == keys(in: sideways.width).upperBound + KeyRowLayout.cardGap)
    #expect(place.frame.maxX - place.short == picture.maxX)
    #expect(place.frame.maxX <= sideways.width)
    #expect(place.frame.minY == picture.maxY + PictureRoom.gap)
    #expect(place.frame.height == row)
  }

  @Test("where the row parts at a fold the card stands from the fold to a gap before the row's last cards")
  func parted() throws {
    let duo = CGSize(width: 935, height: 553)
    let place = try #require(place(duo, keys: 64...447.5, fold: 447.5...487.5, laneEnd: 777.5))
    #expect(place.inLine)
    #expect(place.frame.minX == 487.5)
    #expect(place.frame.maxX == 777.5)
  }

  @Test("under an upright iPhone's keys the ground holds the tip where it has the room for the files card under it too")
  func holdsTip() throws {
    let phone = CGSize(width: 386, height: 724)
    let under = try #require(place(phone, keys: 0...386))
    #expect(under.holdsTip(at: .large))
    var low = under
    low.frame.size.height = NoteCardLayout.leastUnder(at: .large)
    #expect(!low.holdsTip(at: .large))
    // With Echo's keyboard up nothing is free under the keys, and in their line the ground is as tall as they are.
    #expect(place(phone, keyboard: 300, keys: 0...386) == nil)
    let beside = try #require(place(sideways, keys: keys(in: sideways.width)))
    #expect(!beside.holdsTip(at: .large))
  }

  @Test("on the smaller iPhones the tip over the files card goes on into the home indicator's room, clear of the edge")
  func intoTheMargin() throws {
    // An iPhone 16's room and a 13 mini's, a MacBook Pro's screen in them.
    for whole in [CGSize(width: 377, height: 705), CGSize(width: 359, height: 674)] {
      let place = GroundCardPlace.place(
        in: PictureRoom(whole: whole, row: row),
        display: CGSize(width: 3024, height: 1964),
        rests: true,
        keys: 0...whole.width,
        at: .large,
        margin: 34
      )
      let under = try #require(place)
      #expect(under.holdsTip(at: .large))
      #expect(under.frame.maxY == whole.height + 34 - GroundCardPlace.edge)
    }
  }

  @Test("in the keys' empty place on a keyboard the card ends over it, taking none of the margin under the room")
  func overAKeyboard() throws {
    let place = GroundCardPlace.place(
      in: PictureRoom(whole: CGSize(width: 653, height: 835), row: 300, keyboard: 400),
      display: display,
      rests: true,
      keys: nil,
      at: .accessibility1,
      margin: 34
    )
    #expect(try #require(place).frame.maxY == 435)
  }

  @Test("a card taller than the keys' line grows up from its foot, and one under the keys grows down")
  func grows() throws {
    let beside = try #require(place(sideways, keys: keys(in: sideways.width)))
    #expect(beside.anchor == .bottomLeading)
    #expect(beside.corner == CGPoint(x: beside.frame.minX, y: beside.frame.maxY))
    let under = try #require(place(upright, keys: keys(in: upright.width)))
    #expect(under.anchor == .topLeading)
    #expect(under.corner == under.frame.origin)
  }

  @Test("the card ends with the picture while its words fit so on one line, and spreads past it where they don't")
  func width() throws {
    let place = try #require(place(sideways, keys: keys(in: sideways.width)))
    let toPicture = place.frame.width - place.short
    #expect(place.short > 0)
    #expect(place.width(natural: toPicture) == toPicture)
    #expect(place.width(natural: toPicture + 1) == place.frame.width)
  }

  @Test("on a keyboard and past Fit the card stays in the keys' line")
  func withTheRow() throws {
    let keys = keys(in: sideways.width)
    #expect(try #require(place(sideways, keyboard: 300, keys: keys)).frame.maxY == sideways.height - 300)
    #expect(try #require(place(sideways, rests: false, keys: keys)).frame.maxY == sideways.height)
  }

  @Test("where the keys leave too little beside them the card lines up under them, while the picture leaves it room")
  func under() throws {
    let keys = keys(in: upright.width)
    let place = try #require(place(upright, keys: keys))
    let picture = picture(in: upright)
    #expect(!place.inLine)
    #expect(place.frame.minX == keys.lowerBound && place.frame.maxX == keys.upperBound)
    #expect(place.frame.minY == picture.maxY + PictureRoom.gap + row + PictureRoom.gap)
    #expect(place.frame.maxY == upright.height)
    #expect(self.place(upright, rests: false, keys: keys) == nil)
  }

  @Test("under a fold across the page the card stands under the keys, but never over the trackpad there")
  func overNoTrackpad() throws {
    let keys = keys(in: upright.width)
    var room = PictureRoom(whole: upright, row: row, fold: 520...560)
    let place = GroundCardPlace.place(in: room, display: display, rests: true, keys: keys, at: .large)
    #expect(try #require(place).frame.minY == 560 + PictureRoom.gap + row + PictureRoom.gap)
    room.deck = true
    #expect(GroundCardPlace.place(in: room, display: display, rests: true, keys: keys, at: .large) == nil)
  }

  @Test("with nothing in the keys' place the card stands there, in the middle")
  func alone() throws {
    let place = try #require(place(upright, keys: nil))
    let picture = picture(in: upright)
    #expect(place.inLine)
    #expect(place.frame.midX == upright.width / 2)
    #expect(place.frame.minY == picture.maxY + PictureRoom.gap)
  }

  @Test("in a row's place of two lines the card is one line tall")
  func oneLine() throws {
    let room = PictureRoom(whole: upright, row: row * 2)
    let place = GroundCardPlace.place(in: room, display: display, rests: true, keys: nil, at: .large)
    let line = KeyRowFit.height(key: KeyRowLayout.key)
    #expect(try #require(place).frame.height == line)
  }

  @Test("a card whose larger text needs more room than the keys leave, or an accessibility size's, leaves their line")
  func largerText() throws {
    #expect(place(sideways, keys: keys(in: sideways.width), at: .xxxLarge, key: KeyRowLayout.key * 1.4) == nil)
    #expect(place(sideways, keys: keys(in: sideways.width), at: .accessibility1) == nil)
    #expect(try #require(place(upright, keys: nil, at: .accessibility1)).inLine == false)
  }

  @Test("no fold runs through the card")
  func fold() throws {
    let fold: ClosedRange<CGFloat> = 382...422
    let under = try #require(place(upright, keys: keys(in: upright.width), fold: fold))
    #expect(under.frame.minX == fold.upperBound)
    let late: ClosedRange<CGFloat> = 830...870
    let beside = try #require(place(sideways, keys: keys(in: sideways.width), fold: late))
    #expect(beside.frame.minX == late.upperBound)
  }
}
