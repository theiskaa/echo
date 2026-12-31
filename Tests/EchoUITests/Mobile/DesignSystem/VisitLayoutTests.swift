import SwiftUI
import Testing

@testable import EchoUI

struct VisitLayoutTests {
  // An iPhone 17 Pro upright, and the picture's room under its bar.
  private static let upright = CGSize(width: 402, height: 874)
  private static let uprightInsets = EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0)
  private static let uprightRoom = CGSize(width: 386, height: 726)
  // The same phone held sideways.
  private static let sideways = CGSize(width: 874, height: 402)
  private static let sidewaysInsets = EdgeInsets(top: 0, leading: 62, bottom: 21, trailing: 62)
  private static let sidewaysRoom = CGSize(width: 638, height: 402)

  // The person controlling Studio with the keys row, its tip up.
  private func visit(trackpad: Bool = false) -> MobileMainState {
    var state = PreviewStates.mobileKeys(PreviewStates.keyRowPasteTip)
    state.picture?.trackpadRoom = trackpad
    state.picture?.rowCards = PreviewStates.watchingBar.cards
    return state
  }

  private func upright(
    _ state: MobileMainState,
    divisions: [CGRect] = [],
    keyboard: CGFloat = .zero,
    strip: CGFloat = .zero,
    paletteRisen: Bool = false
  ) -> VisitLayout {
    VisitLayout(
      state: state,
      page: Self.upright,
      insets: Self.uprightInsets,
      whole: Self.uprightRoom,
      divisions: divisions,
      keyboard: keyboard,
      strip: strip,
      paletteRisen: paletteRisen
    )
  }

  private func sideways(_ state: MobileMainState, keyboard: CGFloat = .zero) -> VisitLayout {
    VisitLayout(
      state: state,
      page: Self.sideways,
      insets: Self.sidewaysInsets,
      whole: Self.sidewaysRoom,
      keyboard: keyboard
    )
  }

  @Test("on an upright phone the files card and the tip stand under the keys row, and the tip not over it too")
  func tallRoom() {
    let layout = upright(visit())
    #expect(layout.stand == nil)
    #expect(layout.cardInsets == EdgeInsets(top: 0, leading: 8, bottom: 34, trailing: 8))
    #expect(layout.room == PictureRoom(whole: Self.uprightRoom, row: 48, rowAtRest: 48))
    #expect(layout.filesPlace?.frame == CGRect(x: 0, y: 520, width: 386, height: 220))
    #expect(layout.groundTip == PreviewStates.pasteTip)
    #expect(layout.keys != nil)
    #expect(layout.keys?.tip == nil)
    #expect(layout.railKeys == nil)
  }

  @Test("on an upright phone in Trackpad mode the pad has the tip and the files card, and neither the row nor the page")
  func tallRoomWithPad() {
    let layout = upright(visit(trackpad: true))
    #expect(layout.keys != nil)
    #expect(layout.keys?.tip == nil)
    #expect(layout.groundTip == nil)
    #expect(layout.filesPlace == nil)
    // Across the row, its foot the gap over it, so the card of the Mac's windows covers all of it.
    #expect(layout.pad?.minX == 0 && layout.pad?.width == 386)
    #expect(layout.pad?.maxY == -PictureRoom.gap)
  }

  @Test("while the person talks to type no finger finds a key, and no tip stands in the page")
  func talking() {
    var state = visit()
    state.keys?.talk = PreviewStates.talkWords
    let layout = upright(state)
    #expect(layout.touchedKeys == nil)
    #expect(upright(visit()).touchedKeys == .row)
    #expect(layout.groundTip == nil)
    #expect(layout.slot == upright(visit()).slot)
    #expect(layout.room == upright(visit()).room)
  }

  @Test("on an iPhone SE at the keys' largest text, what the person says has two lines, on the pad or over the row")
  func talkingOnTheSmallest() {
    var state = visit(trackpad: true)
    state.keys?.talk = PreviewStates.talkReturn
    let size = DynamicTypeSize.accessibility1
    let layout = VisitLayout(
      state: state,
      page: CGSize(width: 375, height: 667),
      insets: EdgeInsets(top: 20, leading: 0, bottom: 0, trailing: 0),
      whole: CGSize(width: 359, height: 585),
      key: KeyRowLayout.keyMost,
      at: size
    )
    let over = (layout.room.rowTop ?? layout.room.fitting.height) - KeyRowLayout.lift - KeyRowLayout.panelMargin
    #expect(layout.padTalks || over >= TalkLayout.height(lines: TalkLayout.leastLines, at: size))
    #expect(over >= TalkLayout.height(lines: 1, at: size, words: .largest))
  }

  @Test("a phone held sideways has the keys and their tip on a rail, clear of the files card, and no row's place")
  func wideRoom() {
    let layout = sideways(visit())
    #expect(layout.railsStand)
    #expect(layout.cardInsets == EdgeInsets(top: 0, leading: 118, bottom: 0, trailing: 118))
    #expect(layout.room == PictureRoom(whole: Self.sidewaysRoom, rowAtRest: 48, rail: .leading))
    #expect(layout.railKeys?.tip == PreviewStates.pasteTip)
    #expect(layout.filesTop == 317)
    #expect(layout.filesPlace == nil)
  }

  @Test("a fold down the room parts what stands at its foot: the keys and the strip before it, the files card past it")
  func foldedDown() throws {
    var state = visit()
    state.keys = nil
    let layout = VisitLayout(
      state: state,
      page: CGSize(width: 951, height: 669),
      insets: EdgeInsets(top: 82, leading: 0, bottom: 34, trailing: 0),
      whole: CGSize(width: 935, height: 553),
      divisions: [CGRect(x: 447.5, y: -82, width: 40, height: 669)]
    )
    #expect(layout.room.fold == nil)
    #expect(layout.loneStripSpan.upperBound == 447.5)
    #expect(layout.loneStripSpan.lowerBound > 0)
    let keys = VisitLayout(
      state: visit(),
      page: CGSize(width: 951, height: 669),
      insets: EdgeInsets(top: 82, leading: 0, bottom: 34, trailing: 0),
      whole: CGSize(width: 935, height: 553),
      divisions: [CGRect(x: 447.5, y: -82, width: 40, height: 669)]
    )
    let files = try #require(keys.filesPlace)
    #expect(files.inLine)
    #expect(files.frame.minX >= 487.5)
    #expect(files.frame.maxX < 935 - KeyRowFit.height(key: KeyRowLayout.key))
  }

  @Test("a fold across the room has the picture over it, and under it the keys row with the files card and the tip")
  func foldedRoom() {
    let layout = upright(visit(), divisions: [CGRect(x: 0, y: 343, width: 386, height: 40)])
    #expect(layout.room.fold == 343...383)
    #expect(layout.room.rowTop == 391)
    #expect(layout.filesPlace?.frame == CGRect(x: 0, y: 447, width: 386, height: 293))
    #expect(layout.groundTip == PreviewStates.pasteTip)
  }

  @Test("the row stays on the keyboard with a fold across the room, and a low one holds the strip under the fold")
  func keyboardUpUnderFold() {
    let across = [CGRect(x: 0, y: 343, width: 386, height: 40)]
    let flat = upright(visit(), keyboard: 336).room.keyboard
    #expect(upright(visit(), divisions: across, keyboard: 336).room.keyboard == flat)
    var state = visit()
    state.strip = PreviewStates.stripLine
    let low = upright(state, divisions: across, keyboard: 69)
    let bar = upright(visit(), keyboard: 69).room.keyboard
    #expect(low.room.keyboard == bar)
    #expect(upright(state, divisions: across, keyboard: 69, strip: low.stripMost).room.keyboard == bar)
    #expect(upright(state, keyboard: 69).stripMost == .infinity)
  }

  @Test("Echo's keyboard leaves the picture its room, lifts the row onto it, and takes the ground under the row")
  func keyboardUp() {
    let layout = upright(visit(), keyboard: 336)
    #expect(layout.room.fitting == upright(visit()).room.fitting)
    #expect(layout.room.keyboard == 310)
    #expect(layout.filesPlace == nil)
    #expect(layout.groundTip == nil)
    #expect(layout.keys?.tip == PreviewStates.pasteTip)
  }

  @Test("beside the rails Echo's keyboard brings the keys to the picture's foot, and the rail has none then")
  func keyboardUpBesideRails() {
    let layout = sideways(visit(), keyboard: 200)
    #expect(layout.railsStand)
    #expect(layout.room.row == 48)
    #expect(layout.room.fitting == Self.sidewaysRoom)
    #expect(layout.railKeys == nil)
  }

  @Test("the files card stays where it is as the keys row makes way for the command palette")
  func paletteRises() {
    let layout = upright(visit(), paletteRisen: true)
    #expect(layout.keys == nil)
    #expect(layout.filesPlace == upright(visit()).filesPlace)
  }
}
