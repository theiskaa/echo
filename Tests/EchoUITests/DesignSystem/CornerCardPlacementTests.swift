import CoreGraphics
import SwiftUI
import Testing

@testable import EchoUI

/// Where the files card stands on the picture on iOS, and the room it has there, clear of what else stands on it.
struct CornerCardPlacementTests {
  // An upright phone's wide picture, and a sideways phone's upright display beside the rail.
  private let upright = CGSize(width: 386, height: 241)
  private let portraitBesideRail = CGSize(width: 226, height: 402)

  @Test("alone on the picture, the card stands at the bottom right as wide as its widest, inside its insets")
  func alone() {
    let placed = CornerCardPlacement.place(picture: upright)
    #expect(placed.side == .trailing)
    #expect(!placed.atTop)
    #expect(placed.fit(at: .large) == .whole)
    #expect(placed.fit(at: .accessibility1) == .stacked)
    #expect(placed.room.width == CornerCardLayout.width)
    #expect(placed.room.height == upright.height - CornerCardLayout.inset * 2)
  }

  @Test("on a narrow picture the card is no wider than the picture less its insets, its buttons under its words")
  func narrow() {
    // An upright display's on a folded iPhone Duo.
    let picture = CGSize(width: 284, height: 505)
    let placed = CornerCardPlacement.place(picture: picture)
    #expect(placed.room.width == picture.width - CornerCardLayout.inset * 2)
    #expect(placed.fit(at: .large) == .stacked)
  }

  @Test("beside the rail it leaves the pad's corner free, in the other bottom corner, for either hand")
  func clearOfThePadCorner() {
    let wide = CGSize(width: 400, height: 402)
    for leftHanded in [false, true] {
      let placed = CornerCardPlacement.place(picture: wide, padOnPicture: true, leftHanded: leftHanded, padCorner: true)
      let corner = TouchLayout.padCornerPlace.width + CornerCardLayout.inset
      #expect(placed.side == (leftHanded ? .trailing : .leading))
      #expect(placed.room.width == wide.width - CornerCardLayout.inset * 2 - corner)
      #expect(placed.raise == .zero)
    }
  }

  @Test("on a picture wide enough for it beside the pad's corner, it keeps its whole width")
  func wideBesideThePadCorner() {
    let wide = CGSize(width: 640, height: 360)
    let placed = CornerCardPlacement.place(picture: wide, padOnPicture: true, padCorner: true)
    #expect(placed.room.width == CornerCardLayout.width)
    #expect(placed.raise == .zero)
  }

  @Test("beside the rail on a picture too narrow for it beside the pad's corner, it stands over the corner instead")
  func overThePadCorner() {
    let placed = CornerCardPlacement.place(picture: portraitBesideRail, padOnPicture: true, padCorner: true)
    let raise = TouchLayout.padCornerPlace.height + CornerCardLayout.inset
    #expect(placed.room.width == portraitBesideRail.width - CornerCardLayout.inset * 2)
    #expect(placed.raise == raise)
    #expect(placed.fit(at: .large) == .stacked)
    let room = portraitBesideRail.height - CornerCardLayout.inset * 2 - raise
    #expect(placed.room.height == room)
  }

  @Test("under stats over its corner it stands below them, where there is room for it")
  func underTheStats() {
    let stats = CGRect(x: 186, y: 110, width: 188, height: 60)
    let placed = CornerCardPlacement.place(picture: CGSize(width: 386, height: 300), stats: stats)
    #expect(!placed.atTop)
    #expect(placed.room.height == 300 - CornerCardLayout.inset - stats.maxY - CornerCardLayout.noteGap)
  }

  @Test("stats in another corner leave the card its whole room")
  func statsElsewhere() {
    let wide = CGSize(width: 700, height: 241)
    let stats = CGRect(x: 500, y: 110, width: 188, height: 60)
    let placed = CornerCardPlacement.place(picture: wide, padOnPicture: true, stats: stats)
    #expect(placed.side == .leading)
    #expect(placed.room.height == wide.height - CornerCardLayout.inset * 2)
  }

  @Test("stats filling the picture's foot move the card to its top left, above them")
  func overTheStats() {
    let stats = CGRect(x: 12, y: 110, width: 362, height: 110)
    let placed = CornerCardPlacement.place(picture: upright, stats: stats)
    #expect(placed.atTop)
    #expect(placed.side == .leading)
    let room = upright.width - CornerCardLayout.inset * 2
    #expect(placed.room.width == min(CornerCardLayout.width, room))
    #expect(placed.room.height == stats.minY - CornerCardLayout.inset - CornerCardLayout.noteGap)
  }

  @Test("the card keeps clear of the speaker at the picture's top right, at the foot and at the top")
  func clearOfTheSpeaker() {
    let atFoot = CornerCardPlacement.place(picture: portraitBesideRail, padOnPicture: true, speaker: true)
    let top = portraitBesideRail.height - CornerCardLayout.inset - atFoot.room.height
    #expect(top >= ViewerLayout.soundFoot)
    let stats = CGRect(x: 12, y: 110, width: 362, height: 110)
    let atTop = CornerCardPlacement.place(picture: upright, speaker: true, stats: stats)
    let reach = (ViewerLayout.soundReach - ViewerLayout.soundButton) / 2
    let speaker = upright.width - ViewerLayout.soundInset - ViewerLayout.soundButton - reach
    #expect(atTop.atTop)
    #expect(CornerCardLayout.inset + atTop.room.width <= speaker)
  }

  @Test("a keyboard covering the picture's foot, or the bar its top, leaves the card only the room between")
  func coveredFootAndHead() {
    let placed = CornerCardPlacement.place(picture: upright, foot: 80, head: 20)
    #expect(placed.room.height == upright.height - 80 - 20 - CornerCardLayout.inset * 2)
  }

  @Test("a picture too small for any card leaves it no room, never less than none")
  func noRoom() {
    let placed = CornerCardPlacement.place(picture: CGSize(width: 20, height: 20), padOnPicture: true, padCorner: true)
    #expect(placed.room == .zero)
  }
}
