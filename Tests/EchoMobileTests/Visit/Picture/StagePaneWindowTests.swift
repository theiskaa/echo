import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// The picture going to a window the person chose, and Echo's keyboard coming there.
@MainActor
struct StagePaneWindowTests {
  private let clock = ManualClock()
  private let builtIn = DisplayInfo.retina14
  // An upright phone's room.
  private let room = PictureRoom(whole: CGSize(width: 386, height: 700))
  // Where the Mac listed the window.
  private let listed = CGRect(x: 0.1, y: 0.1, width: 0.6, height: 0.6)
  // What shows of a window of another of AeroSpace's workspaces.
  private let parked = CGRect(x: 0.9995, y: 0.9065, width: 0.0005, height: 0.0935)
  private let caret = Region(x: 20000, y: 30000, width: 60, height: 1300)

  // A pane controlling Studio's built-in display at Fit.
  private func pane() -> StagePane {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.room(room)
    pane.show(display: builtIn)
    pane.input.show(.controlling)
    return pane
  }

  private func placed(_ id: UInt32 = 7) throws -> WindowPlaced {
    let place = try #require(Region(x: 13000, y: 6000, width: 26000, height: 56000))
    return WindowPlaced(window: id, display: builtIn.id, place: place)
  }

  // The zoom a window as wide as this share of the display fills the room across at.
  private func across(_ share: CGFloat) -> PictureZoom {
    .zoomed(room.whole.width / (share * CGFloat(builtIn.pointWidth)))
  }

  @Test("the picture zooms once, to where the Mac says the window stands, and not to where it was listed")
  func goesWhereItStands() async throws {
    let pane = pane()
    let zooms = Recorder<PictureZoom>()
    pane.stage.zoom = { zoom, _, _ in
      zooms.record(zoom)
      return .noStage
    }
    pane.show(window: 7, listed: listed, on: builtIn.id)
    pane.windowPlaced(try placed(9))
    #expect(zooms.all.isEmpty)
    let word = try placed()
    pane.windowPlaced(word)
    clock.advance(by: StagePane.windowWait)
    await MainActor.turn()
    #expect(zooms.all == [across(word.place.shares.width)])
    #expect(pane.middle == CGPoint(x: word.place.shares.midX, y: word.place.shares.midY))
  }

  @Test("with no word in half a second the picture zooms to where the window was listed, and goes on to a late one")
  func noWord() async throws {
    let pane = pane()
    pane.show(window: 7, listed: listed, on: builtIn.id)
    #expect(pane.zoom == .fit)
    await clock.until(asleep: StagePane.windowWait)
    clock.advance(by: StagePane.windowWait)
    await untilObserved { pane.zoom != .fit }
    #expect(pane.zoom == across(listed.width))
    let word = try placed()
    pane.windowPlaced(word)
    #expect(pane.zoom == across(word.place.shares.width))
    pane.movedByHand(to: nil)
    pane.windowPlaced(WindowPlaced(window: 7, display: builtIn.id, place: caret ?? word.place))
    #expect(pane.zoom == across(word.place.shares.width))
  }

  @Test("a pan before the picture went to the window keeps it where it is, once the wait is over too")
  func pannedWhileWaiting() async throws {
    let pane = pane()
    pane.show(window: 7, listed: listed, on: builtIn.id)
    pane.movedByHand(to: nil)
    let timer = pane.windowTimer
    await clock.until(asleep: StagePane.windowWait)
    clock.advance(by: StagePane.windowWait)
    await timer?.value
    #expect(pane.zoom == .fit && pane.chosenWindow == nil)
  }

  @Test("the keyboard coming at a window, or before the picture is there, keeps its zoom, and gives back its middle")
  func keyboardKeepsTheZoom() throws {
    for comesFirst in [false, true] {
      let pane = pane()
      let word = try placed()
      pane.show(window: 7, listed: listed, on: builtIn.id)
      if !comesFirst {
        pane.windowPlaced(word)
      }
      pane.heard(Focus(window: nil, caret: caret, field: .text, turn: 1))
      pane.input.typing = true
      if comesFirst {
        #expect(pane.zoom == .fit)
        pane.windowPlaced(word)
      }
      let stands = across(word.place.shares.width)
      #expect(pane.zoom == stands)
      pane.scrolled(to: CGPoint(x: 0.4, y: 0.8))
      pane.input.keyboardHidden()
      #expect(pane.zoom == stands)
      #expect(pane.middle == CGPoint(x: word.place.shares.midX, y: word.place.shares.midY))
    }
  }

  @Test("a zoom to type held from before, or a click just before, takes nothing from the window's zoom")
  func nothingFromBefore() throws {
    let pane = pane()
    let picture = CGSize(width: 1512, height: 982)
    pane.input.typing = true
    #expect(pane.zoom == .zoomed(1))
    pane.keyboardWent(byPerson: false)
    pane.input.typing = false
    let away = CGPoint(x: 1500, y: 20)
    pane.input.press(Click.primary, at: away, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    pane.input.release(Click.primary, at: away, in: picture)
    var kept: [KeptZoom?] = []
    pane.events.keepZoom = { _, zoom in kept.append(zoom) }
    pane.show(window: 7, listed: listed, on: builtIn.id)
    let word = try placed()
    pane.windowPlaced(word)
    #expect(kept == [nil])
    pane.input.typing = true
    pane.input.keyboardHidden()
    #expect(pane.zoom == across(word.place.shares.width))
  }

  @Test("once the person zooms by hand, or types elsewhere than in the window, the keyboard zooms to type again")
  func leavesTheWindow() throws {
    let zoomed = pane()
    zoomed.show(window: 7, listed: listed, on: builtIn.id)
    zoomed.windowPlaced(try placed())
    zoomed.movedByHand(to: 0.5)
    zoomed.zoomed(to: .zoomed(0.5), middle: StagePane.centre)
    zoomed.input.typing = true
    #expect(zoomed.zoom == .zoomed(1))
    let elsewhere = pane()
    elsewhere.show(window: 7, listed: listed, on: builtIn.id)
    elsewhere.windowPlaced(try placed())
    let far = Region(x: 60000, y: 100, width: 60, height: 1068)
    elsewhere.heard(Focus(window: nil, caret: far, field: .text, turn: 1))
    elsewhere.input.typing = true
    #expect(elsewhere.zoom.value(fit: 0.25) > 0.9)
  }

  @Test("focus coming with a window just opened brings no keyboard, until the person clicks in a field there")
  func keyboardByTheWindow() async throws {
    for goes in [false, true] {
      let pane = pane()
      pane.heard(Focus(window: nil, caret: nil, field: .notText, turn: 0))
      if goes {
        // A window as large as the display, which shows at Fit.
        let whole = try #require(Region(x: 0, y: 0, width: .max, height: .max))
        pane.show(window: 7, listed: listed, on: builtIn.id)
        pane.windowPlaced(WindowPlaced(window: 7, display: builtIn.id, place: whole))
      } else {
        pane.staysForWindow()
      }
      try await focus(pane, turn: 1)
      #expect(!pane.input.typing && pane.zoom == .fit)
      click(pane)
      try await focus(pane, turn: 2)
      await eventually { pane.input.typing }
      #expect(pane.input.typing && pane.zoom != .fit)
    }
  }

  @Test("with the keyboard up, a window just opened shows whole, and its caret is followed once the person types")
  func caretOfTheWindow() async throws {
    let pane = pane()
    pane.input.typing = true
    pane.show(window: 7, listed: listed, on: builtIn.id)
    pane.windowPlaced(try placed())
    pane.heard(Focus(window: nil, caret: caret, field: .text, turn: 1))
    #expect(pane.followedCaret == nil)
    pane.input.type("a")
    #expect(pane.followedCaret != nil)
  }

  @Test("with the picture to stay for windows, the caret of one just opened moves nothing where it was zoomed by hand")
  func staysZoomed() {
    let pane = pane()
    pane.zoomed(to: .zoomed(1), middle: StagePane.centre)
    pane.staysForWindow()
    pane.heard(Focus(window: nil, caret: caret, field: .text, turn: 1))
    #expect(pane.followedCaret == nil)
  }

  @Test("a shortcut's focus brings the keyboard and zooms to type, also just after a window was opened")
  func shortcutAfterTheWindow() async throws {
    let pane = pane()
    pane.heard(Focus(window: nil, caret: nil, field: .notText, turn: 0))
    pane.staysForWindow()
    pane.input.clickAim.acted()
    try await focus(pane, turn: 1)
    await eventually { pane.input.typing }
    #expect(pane.input.typing && pane.zoom != .fit)
  }

  @Test("a window on another display leaves that display's own zoom kept, though it opens before the window is back")
  func otherDisplaysZoom() throws {
    let pane = pane()
    var kept: [UInt32: KeptZoom] = [2: KeptZoom(zoom: 0.5, middle: StagePane.centre)]
    pane.events.keptZoom = { kept[$0] }
    pane.events.keepZoom = { kept[$0] = $1 }
    pane.show(window: 7, listed: parked, on: 2)
    pane.show(display: .screen(2, width: 3024, height: 1964, scale: 2))
    #expect(pane.zoom == .fit)
    let place = try placed().place
    pane.windowPlaced(WindowPlaced(window: 7, display: 2, place: place))
    #expect(pane.zoom != .fit)
    pane.end()
    #expect(kept[2]?.zoom == 0.5)
  }

  private func click(_ pane: StagePane) {
    let picture = CGSize(width: 1512, height: 982)
    let field = CGPoint(x: 470, y: 450)
    pane.input.press(
      Click.primary,
      at: field,
      in: picture,
      time: .zero,
      by: .keyOrClick,
      reach: ClickCount.pointerReach
    )
    pane.input.release(Click.primary, at: field, in: picture)
  }

  // Focus newly placed in a text field, long enough for Echo's keyboard to follow it.
  private func focus(_ pane: StagePane, turn: UInt8) async throws {
    pane.heard(Focus(window: nil, caret: caret, field: .text, turn: turn))
    await clock.until(asleep: FieldKeyboard.showAfter)
    clock.advance(by: FieldKeyboard.showAfter)
    await MainActor.turn()
  }

  @Test("a window that didn't open isn't gone to once the wait for its place is over")
  func didNotOpen() async {
    let pane = pane()
    pane.show(window: 7, listed: listed, on: builtIn.id)
    await clock.until(asleep: StagePane.windowWait)
    pane.windowPlaced(nil)
    clock.advance(by: StagePane.windowWait)
    await MainActor.turn()
    #expect(pane.zoom == .fit && pane.chosenWindow == nil)
  }

  @Test("a window's zoom isn't kept as the person's own for the display, nor learned from as the zoom to type")
  func keptAlone() throws {
    let pane = pane()
    var kept: [KeptZoom?] = []
    pane.events.keepZoom = { _, zoom in kept.append(zoom) }
    pane.zoomed(to: .zoomed(0.5), middle: StagePane.centre)
    pane.show(window: 7, listed: listed, on: builtIn.id)
    pane.windowPlaced(try placed())
    pane.input.typing = true
    pane.movedByHand(to: 1.6)
    #expect(pane.typingZoom.zoom == 1)
    let again = self.pane()
    again.events.keepZoom = { _, zoom in kept.append(zoom) }
    again.zoomed(to: .zoomed(0.5), middle: StagePane.centre)
    again.show(window: 7, listed: listed, on: builtIn.id)
    again.windowPlaced(try placed())
    again.end()
    #expect(kept.compactMap(\.?.zoom) == [0.5, 0.5])
  }

  @Test("the window's zoom goes by the room with no keyboard, and fills it again as the keys row goes, not once panned")
  func roomChanges() throws {
    let pane = pane()
    var covered = room
    covered.keyboard = 336
    pane.room(covered)
    pane.show(window: 7, listed: listed, on: builtIn.id)
    let tall = try #require(Region(x: 13000, y: 0, width: 20000, height: .max))
    pane.windowPlaced(WindowPlaced(window: 7, display: builtIn.id, place: tall))
    // All of it down the room with that much for the picture, over the trackpad.
    let down = { (room: PictureRoom) in
      let open = self.pane()
      open.room(room)
      let shown = open.stands(at: .zoomed(1))?.shown
      return shown.map { PictureZoom.zoomed($0.height / CGFloat(builtIn.pointHeight)) }
    }
    #expect(pane.zoom == down(room))
    var row = room
    row.row = 60
    pane.room(row)
    #expect(down(row) != down(room))
    #expect(pane.zoom == down(row))
    pane.movedByHand(to: nil)
    pane.room(room)
    #expect(pane.zoom == down(row))
  }

  @Test("where all of the Mac reads well, as on an iPad, the picture keeps its zoom for a window")
  func keepsItsZoom() throws {
    let pane = pane()
    pane.room(PictureRoom(whole: CGSize(width: 1357, height: 900)))
    pane.show(window: 7, listed: listed, on: builtIn.id)
    pane.windowPlaced(try placed())
    #expect(pane.zoom == .fit && pane.chosenWindow?.isReached == true)
  }

  @Test("the picture never goes to the sliver of a window parked at the display's corner, but to it once it is back")
  func parkedAway() async throws {
    let pane = pane()
    let sliver = try #require(Region(x: 65500, y: 59400, width: 34, height: 6100))
    pane.show(window: 7, listed: parked, on: builtIn.id)
    pane.windowPlaced(WindowPlaced(window: 7, display: builtIn.id, place: sliver))
    clock.advance(by: StagePane.windowWait)
    await MainActor.turn()
    #expect(pane.zoom == .fit)
    let word = try placed()
    pane.windowPlaced(word)
    #expect(pane.zoom == across(word.place.shares.width))
  }

  @Test("a window parked at the display's corner that never comes back is given up, the picture as it was")
  func staysParked() async {
    let pane = pane()
    pane.show(window: 7, listed: parked, on: builtIn.id)
    await clock.until(asleep: StagePane.returnWait)
    clock.advance(by: StagePane.returnWait)
    await MainActor.turn()
    #expect(pane.chosenWindow == nil && pane.zoom == .fit)
  }
}
