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

  @Test("in full screen words not sent lie on the picture, which stays where it is, and the sides stand over them")
  func stripInFullScreen() {
    var state = visit()
    state.fullScreen = PreviewStates.fullScreenFirst
    let clean = upright(state)
    state.strip = PreviewStates.stripUnsent
    let layout = upright(state, strip: 80)
    #expect(layout.room == clean.room && layout.room.cover == nil)
    #expect(layout.loneStripFoot == Self.uprightInsets.bottom)
    #expect(layout.clear.bottom >= layout.loneStripFoot + 80)
    // Over Echo's keyboard the picture makes way for both.
    #expect(upright(state, keyboard: 300, strip: 80).room.strip >= 80)
  }

  @Test("on a sideways phone the strip stands between full screen's sides, and makes way for what the keys open there")
  func stripBetweenTheSides() {
    var state = visit()
    state.keys = PreviewStates.keyRow
    state.fullScreen = PreviewStates.fullScreenFirst
    state.strip = PreviewStates.stripUnsent
    func layout(_ page: CGSize) -> VisitLayout {
      VisitLayout(state: state, page: page, insets: EdgeInsets(), whole: page, strip: 80)
    }
    let sideways = layout(CGSize(width: 667, height: 375))
    #expect(sideways.stripBetween && !sideways.stripGivesWay)
    let reach = FullScreenLayout.edge + RailLayout.width(key: KeyRowLayout.key)
    #expect(sideways.loneStripSpan.lowerBound > reach && sideways.loneStripSpan.upperBound < 667 - reach)
    state.keys?.talk = PreviewStates.talkWords
    #expect(layout(CGSize(width: 667, height: 375)).stripGivesWay)
    // On a taller glass they stand over it, and so does what the keys open.
    state.keys?.talk = nil
    let upright = layout(CGSize(width: 669, height: 951))
    #expect(!upright.stripBetween && !upright.stripGivesWay)
  }

  @Test("words not sent make way for a talk on any glass, and the picture stays where it is")
  func stripMakesWayForTalk() {
    var state = visit()
    state.strip = PreviewStates.stripUnsent
    for full in [nil, PreviewStates.fullScreenFirst] {
      state.fullScreen = full
      state.keys?.talk = nil
      let quiet = upright(state, strip: 80)
      state.keys?.talk = PreviewStates.talkWords
      let talking = upright(state, strip: 80)
      #expect(!quiet.stripGivesWay && talking.stripGivesWay && talking.room == quiet.room)
    }
  }

  @Test("the stats keep clear of full screen's side from its top down, wherever the side is")
  func statsBesideSide() throws {
    var state = visit()
    #expect(upright(state).statsInset == 0 && upright(state).statsAside == nil)
    state.fullScreen = PreviewStates.fullScreenFirst
    let side = try #require(upright(state).statsAside)
    #expect(side.width >= RailLayout.width(key: KeyRowLayout.key))
    #expect(side.top > FullScreenLayout.corner && side.top < Self.uprightRoom.height / 2)
    // Take Control's card, lower than the tools it gives way to, doesn't bring the stats back.
    state.fullScreen?.leading = nil
    let tools = upright(state).statsAside
    state.fullScreen?.trailing?.content = .ways
    #expect(upright(state).statsAside == tools)
    // Out or away it is told the same, so nothing but the side's own move says when.
    #expect(upright(state).sideIsOut)
    state.fullScreen?.trailing?.isOut = false
    #expect(!upright(state).sideIsOut && upright(state).statsAside == tools)
    #expect(upright(state).statsInset == FullScreenLayout.edge)
  }

  @Test("half open in full screen the strip and the keys' panel stand on one side of the fold, the picture over it")
  func stripBesideFold() {
    var state = visit()
    state.fullScreen = PreviewStates.fullScreenFirst
    state.strip = PreviewStates.stripUnsent
    func layout(_ page: CGSize, _ divisions: [CGRect] = []) -> VisitLayout {
      VisitLayout(state: state, page: page, insets: EdgeInsets(), whole: page, divisions: divisions, strip: 80)
    }
    let book = CGSize(width: 951, height: 669)
    let down = layout(book, [CGRect(x: 455.5, y: 0, width: 40, height: 669)])
    #expect(down.loneStripSpan.upperBound == 455.5 && down.loneStripSpan.lowerBound >= FullScreenLayout.edge)
    #expect(down.loneStripSpan.lowerBound <= 455.5 - TypingRowLayout.leastBesideFold)
    #expect(down.room == layout(book).room)
    // And so does what opens beside the keys.
    let reach = FullScreenLayout.edge + RailLayout.width(key: KeyRowLayout.key) + RailLayout.gap
    #expect(layout(book).sidesPanel == FullScreenLayout.panelWidth && down.sidesPanel == 455.5 - reach)
    // Under one across, it scrolls before it reaches the crease.
    let desk = CGSize(width: 669, height: 951)
    let across = layout(desk, [CGRect(x: 0, y: 455.5, width: 669, height: 40)])
    #expect(951 - across.loneStripFoot - across.stripMost > 495.5)
    #expect(across.room == layout(desk).room && layout(desk).stripMost == .infinity)
  }

  @Test("on an upright phone the files card and the tip stand between the picture and the keys, and the tip not twice")
  func tallRoom() {
    let layout = upright(visit())
    #expect(layout.stand == nil)
    #expect(layout.cardInsets == EdgeInsets(top: 0, leading: 8, bottom: 34, trailing: 8))
    #expect(layout.room == PictureRoom(whole: Self.uprightRoom, row: 48, rowAtRest: 48))
    #expect(layout.filesPlace?.frame == CGRect(x: 0, y: 249, width: 386, height: 421))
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
    #expect(layout.cardsPlace?.minX == 0 && layout.cardsPlace?.width == 386)
    #expect(layout.cardsPlace?.maxY == -PictureRoom.gap)
  }

  @Test("the card of windows has the trackpad's place in Touch too, and what is said a card over the keys there")
  func cardsPlaceInTouch() {
    let touch = upright(visit())
    #expect(touch.cardsPlace == upright(visit(trackpad: true)).cardsPlace)
    #expect(touch.groundTalks && !touch.padTalks)
    var full = visit()
    full.fullScreen = PreviewStates.fullScreenFirst
    for none in [upright(full), sideways(visit(), keyboard: 200)] {
      #expect(none.cardsPlace == nil && !none.groundTalks)
    }
  }

  @Test("what the person opens over the keys has the ground there: the tip and the files card give way until it goes")
  func opensOverTheGround() {
    func layout(keyboard: CGFloat = .zero, _ open: (inout KeyRowState) -> Void = { _ in }) -> VisitLayout {
      var state = visit()
      state.picture?.chrome.transfer = PreviewStates.mobileSending
      state.keys.map { keys in
        var keys = keys
        open(&keys)
        state.keys = keys
      }
      return upright(state, keyboard: keyboard)
    }
    #expect(layout().groundTip != nil && !layout().filesGiveWay && !layout(keyboard: 336).filesGiveWay)
    let windows = layout { $0.windows = PreviewStates.windowCard }
    #expect(windows.groundTip == nil && windows.filesGiveWay)
    #expect(windows.filesPlace == layout().filesPlace)
    // The commands and what they say leave the files card its room where the ground is tall, and none over Echo's
    // keyboard.
    let panel = { (keys: inout KeyRowState) in keys.panel = PreviewStates.keyRowCommands.panel }
    let talk = { (keys: inout KeyRowState) in keys.talk = PreviewStates.talkWords }
    for open in [panel, talk] {
      #expect(layout(open).groundTip == nil && !layout(open).filesGiveWay)
      #expect(layout(keyboard: 336, open).filesGiveWay)
    }
    #expect(layout(keyboard: 336) { $0.tip = PreviewStates.pasteMissedTip }.filesGiveWay)
  }

  @Test("a tip that only advises waits while a pad too low for both has a files card, and one that answers shows")
  func adviceWaits() {
    // A folded Duo, whose pad holds a files card and no tip.
    func low(_ change: (inout MobileMainState) -> Void) -> VisitLayout {
      var state = visit(trackpad: true)
      change(&state)
      return VisitLayout(
        state: state,
        page: CGSize(width: 466, height: 678),
        insets: EdgeInsets(top: 44, leading: 0, bottom: 34, trailing: 0),
        whole: CGSize(width: 450, height: 540)
      )
    }
    let advice = low { $0.picture?.chrome.transfer = PreviewStates.mobileBring }
    #expect(advice.waitingTip == PreviewStates.pasteTip && advice.keys?.tip == nil)
    let answer = low {
      $0.picture?.chrome.transfer = PreviewStates.mobileBring
      $0.keys?.tip = PreviewStates.pasteMissedTip
    }
    #expect(answer.waitingTip == nil && answer.keys?.tip == PreviewStates.pasteMissedTip)
    let alone = low { $0.picture?.chrome.transfer = nil }
    #expect(alone.waitingTip == nil && alone.keys?.tip == PreviewStates.pasteTip)
  }

  @Test("a tip over the keys row covers the foot of a picture close over it, but for the way into full screen's place")
  func tipCovers() {
    var state = visit(trackpad: true)
    let covered = upright(state, keyboard: 336)
    #expect(covered.keys?.tip != nil)
    #expect(covered.tipCover > 0)
    let whole = PictureRoom(whole: Self.uprightRoom)
    let picture = whole.fitted(display: state.picture?.shape ?? .zero)
    #expect(covered.tipCover <= picture.height - ViewerLayout.soundFoot)
    #expect(upright(state).tipCover == 0)
    state.keys?.tip = nil
    #expect(upright(state, keyboard: 336).tipCover == 0)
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
    #expect(layout.filesPlace?.frame == CGRect(x: 0, y: 447, width: 386, height: 279))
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

  @Test("Echo's keyboard leaves the picture its room, lifts the row onto it, and leaves files the ground between")
  func keyboardUp() {
    let layout = upright(visit(), keyboard: 336)
    #expect(layout.room.fitting == upright(visit()).room.fitting)
    #expect(layout.room.keyboard == 310)
    #expect(layout.filesPlace?.inLine == false)
    #expect(layout.groundTip == nil)
    #expect(layout.keys?.tip == PreviewStates.pasteTip)
    var sending = visit()
    sending.picture?.chrome.transfer = PreviewStates.mobileBring
    #expect(upright(sending, keyboard: 336).waitingTip == PreviewStates.pasteTip)
  }

  @Test("beside the rails Echo's keyboard brings the keys to the picture's foot, and the rail has none then")
  func keyboardUpBesideRails() {
    let layout = sideways(visit(), keyboard: 200)
    #expect(layout.railsStand)
    #expect(layout.room.row == 48)
    #expect(layout.room.fitting == Self.sidewaysRoom)
    #expect(layout.railKeys == nil)
  }

  @Test("typed text over the picture has the page's ground, and none where it stands clear of it")
  func typingOnPicture() {
    var state = visit(trackpad: true)
    state.strip = PreviewStates.stripLine
    #expect(!upright(state).rowOnPicture)
    #expect(!upright(state, keyboard: 336, strip: 50).rowOnPicture)
    #expect(sideways(state, keyboard: 200).rowOnPicture)
    func folded(_ state: MobileMainState, keyboard: CGFloat) -> VisitLayout {
      VisitLayout(
        state: state,
        page: CGSize(width: 466, height: 678),
        insets: EdgeInsets(top: 44, leading: 0, bottom: 34, trailing: 0),
        whole: CGSize(width: 450, height: 540),
        keyboard: keyboard,
        strip: 50
      )
    }
    #expect(!folded(state, keyboard: .zero).rowOnPicture)
    #expect(folded(state, keyboard: 320).rowOnPicture)
    // Risen clear of the keyboard, the picture has nothing on it.
    state.picture?.lift = 281
    #expect(!folded(state, keyboard: 320).rowOnPicture)
    state.fullScreen = PreviewStates.fullScreenFirst
    #expect(upright(state).rowOnPicture)
  }

  @Test("the files card stays where it is as the keys row makes way for the command palette")
  func paletteRises() {
    let layout = upright(visit(), paletteRisen: true)
    #expect(layout.keys == nil)
    #expect(layout.filesPlace == upright(visit()).filesPlace)
  }
}
