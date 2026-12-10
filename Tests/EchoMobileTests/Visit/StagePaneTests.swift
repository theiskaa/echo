import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneTests {
  private let builtIn = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 3456,
    pixelHeight: 2234,
    pointWidth: 1728,
    pointHeight: 1117
  )
  private let studio = DisplayInfo(
    id: 2,
    name: "",
    pixelWidth: 1920,
    pixelHeight: 1200,
    pointWidth: 1920,
    pointHeight: 1200
  )

  @Test("the control note shows as control first begins in a visit, fades after its hold, and not again in that visit")
  func controlNoteOncePerVisit() async {
    let clock = ManualClock()
    let pane = quietPane(clock: clock)
    pane.begin(ViewerInput(clipboard: .empty, send: { _ in }))
    pane.draw(.studio(.watching))
    #expect(!pane.noteShown)
    pane.draw(.studio(.controlling))
    #expect(pane.noteShown)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.noteHold)
    await eventually { !pane.noteShown }
    pane.draw(.studio(.watching))
    pane.draw(.studio(.controlling))
    #expect(!pane.noteShown)
    pane.end()
    pane.begin(ViewerInput(clipboard: .empty, send: { _ in }))
    pane.draw(.studio(.controlling))
    #expect(pane.noteShown)
  }

  @Test("the switch line plays, and is let go once it has played, or at once as the visit ends")
  func switchLineLetGo() async {
    let clock = ManualClock()
    let pane = quietPane(clock: clock)
    pane.play(.appSwitcher)
    #expect(pane.lines == StageLines(switchLine: .appSwitcher, plays: 1))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.hintLength)
    await eventually { pane.lines.switchLine == nil }
    #expect(pane.lines.plays == 1)
    pane.play(.spotlight)
    pane.end()
    #expect(pane.lines.switchLine == nil)
  }

  @Test("a display of a new shape is told at the size the stage lays out at for it, not the last one's")
  func newShapeWaitsForLayout() {
    let (pane, told) = paneTelling()
    pane.show(scale: .actual)
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 3456, height: 2234))
    pane.show(display: studio)
    pane.resize(CGSize(width: 1920, height: 1200))
    #expect(
      told.all == [
        Viewport(display: 1, width: 3456, height: 2234),
        Viewport(display: 2, width: 1920, height: 1200),
      ]
    )
  }

  @Test("a visit's first display waits for the stage to lay out at its shape, the last visit's size never told")
  func firstDisplayWaits() {
    let (pane, told) = paneTelling()
    pane.resize(CGSize(width: 2360, height: 1640))
    pane.end()
    pane.begin(ViewerInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    pane.show(display: builtIn)
    #expect(told.all.isEmpty)
    pane.resize(CGSize(width: 2360, height: 1526))
    #expect(told.all == [Viewport(display: 1, width: 2360, height: 1526)])
  }

  @Test("the same shape again, as a reconnect shows it, is told at once at the stage's size")
  func sameShapeAtOnce() {
    let (pane, told) = paneTelling()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 2360, height: 1526))
    pane.newSession()
    pane.show(display: builtIn)
    #expect(told.all.count == 2)
  }

  @Test("away, the stage tells nothing as it is laid out, and back it tells the size it ended at")
  func awayHoldsTheViewport() {
    let (pane, told) = paneTelling()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 2360, height: 1526))
    pane.away(true)
    pane.resize(CGSize(width: 1640, height: 1060))
    #expect(told.all.count == 1)
    pane.away(false)
    #expect(told.all.last == Viewport(display: 1, width: 1640, height: 1060))
  }

  @Test("a hidden picture is gone from the layer until it shows again")
  func hiddenPictureLeavesTheLayer() {
    let (pane, _) = paneTelling()
    pane.hide(true)
    #expect(pane.metalLayer.isHidden)
    pane.hide(false)
    #expect(!pane.metalLayer.isHidden)
  }

  // A pane whose visit has begun, and what it tells.
  private func paneTelling() -> (StagePane, Recorder<Viewport>) {
    let pane = quietPane(clock: ManualClock())
    let told = Recorder<Viewport>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    pane.events = events
    pane.begin(ViewerInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    return (pane, told)
  }

  // A pane over a clipboard that holds nothing, with the control shortcut iOS starts with.
  @Test("the card rises so the place clicked shows above what covers the room's foot, and settles as the cover goes")
  func lift() {
    let pane = quietPane(clock: ManualClock())
    let room = CGSize(width: 1000, height: 625)
    pane.show(display: studio)
    pane.room(room)
    pane.covered(52)
    #expect(pane.lift == .zero)
    pane.place(CGPoint(x: 10, y: 600), in: room)
    #expect(pane.lift == 600 - (625 - 52) + KeyboardLift.margin)
    pane.covered(nil)
    #expect(pane.lift == .zero)
    pane.covered(52)
    pane.show(scale: .actual)
    #expect(pane.lift == .zero)
  }

  @Test("control first had in a roomy window points by touch and in a narrow one as a trackpad, kept for the visit")
  func pointingByRoom() {
    let pane = controllablePane()
    pane.room(CGSize(width: 1000, height: 700))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .touch)
    pane.room(CGSize(width: 400, height: 700))
    #expect(pane.input.touchMode == .touch)
    pane.end()
    pane.begin(ViewerInput(clipboard: .empty, send: { _ in }))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .trackpad)
  }

  @Test("the person's pick for the Mac wins over the room")
  func pointingPicked() {
    let pane = controllablePane(picked: .trackpad)
    pane.room(CGSize(width: 1000, height: 700))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .trackpad)
  }

  @Test("the gesture tip waits for the control note to fade, shows for as long, and is told as shown only then")
  func gestureTip() async {
    let clock = ManualClock()
    let pane = controllablePane(clock: clock)
    let shown = Recorder<Void>()
    pane.room(CGSize(width: 1000, height: 700))
    pane.draw(.studio(.controlling))
    pane.showGestureTip { shown.record(()) }
    #expect(pane.noteShown)
    #expect(!pane.gestureTip)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.noteHold)
    await eventually { !pane.noteShown && clock.sleeping == 1 }
    #expect(shown.all.isEmpty)
    clock.advance(by: Motion.noteGap)
    await eventually { pane.gestureTip }
    #expect(shown.all.count == 1)
    pane.draw(.studio(.watching))
    #expect(!pane.gestureTip)
  }

  @Test("a gesture tip cut short by watching before it shows is never told as shown")
  func gestureTipCutShort() async {
    let clock = ManualClock()
    let pane = controllablePane(clock: clock)
    let shown = Recorder<Void>()
    pane.room(CGSize(width: 1000, height: 700))
    pane.draw(.studio(.controlling))
    pane.showGestureTip { shown.record(()) }
    pane.draw(.studio(.watching))
    clock.advance(by: Motion.noteHold + Motion.noteGap)
    await settle()
    #expect(!pane.gestureTip)
    #expect(shown.all.isEmpty)
  }

  @Test("at Fit only what reaches the picture covers the stage; at 100% the row covers its foot")
  func coveredStage() {
    let pane = quietPane(clock: ManualClock())
    let room = CGSize(width: 1000, height: 700)
    pane.show(display: studio)
    pane.room(room)
    pane.covered(52)
    let frame = PictureFit.frame(display: CGSize(width: 1920, height: 1200), in: room)
    #expect(pane.covered.top == .zero)
    #expect(pane.covered.bottom == 52 - (room.height - frame.maxY))
    pane.show(scale: .actual)
    #expect(pane.covered.bottom == 52)
  }

  @Test("at Fit a card risen past the room's top margin goes under the bar by as much as it rose past it")
  func coveredTop() throws {
    let pane = quietPane(clock: ManualClock())
    let room = CGSize(width: 1000, height: 700)
    pane.show(display: studio)
    pane.room(room)
    pane.covered(300)
    let frame = PictureFit.frame(display: CGSize(width: 1920, height: 1200), in: room)
    pane.place(CGPoint(x: 500, y: frame.height - 10), in: frame.size)
    try #require(pane.lift > frame.minY)
    #expect(pane.covered.top == pane.lift - frame.minY)
  }

  // Lets what was started run as far as it goes.
  private func settle() async {
    for _ in 0..<100 {
      await Task.yield()
    }
  }

  private func quietPane(clock: ManualClock) -> StagePane {
    StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
  }

  // A pane whose visit has begun, in a window that is key in an active scene, with the person's pick for the Mac.
  private func controllablePane(picked: TouchMode? = nil, clock: ManualClock = ManualClock()) -> StagePane {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.picked = { picked }
    pane.begin(ViewerInput(clipboard: .empty, send: { _ in }))
    pane.input.keyChanged(true)
    pane.input.activeChanged(true)
    return pane
  }
}
