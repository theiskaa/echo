import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import QuartzCore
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
  // The window the stage lays out in, wider than tall.
  private let window = CGSize(width: 1180, height: 820)
  private let studio = DisplayInfo(
    id: 2,
    name: "",
    pixelWidth: 1920,
    pixelHeight: 1200,
    pointWidth: 1920,
    pointHeight: 1200
  )
  // A Mac screen taller than wide, leaving no room for the trackpad under its picture in an upright window.
  private let tall = DisplayInfo(
    id: 2,
    name: "",
    pixelWidth: 1800,
    pixelHeight: 2880,
    pointWidth: 900,
    pointHeight: 1440
  )

  @Test("the control note shows as control first begins in a visit, fades after its hold, and not again in that visit")
  func controlNoteOncePerVisit() async {
    let clock = ManualClock()
    let pane = quietPane(clock: clock)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.draw(.studio(.watching))
    #expect(!pane.lines.noteShown)
    pane.draw(.studio(.controlling))
    #expect(pane.lines.noteShown)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.noteHold)
    await eventually { !pane.lines.noteShown }
    pane.draw(.studio(.watching))
    pane.draw(.studio(.controlling))
    #expect(!pane.lines.noteShown)
    pane.end()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.draw(.studio(.controlling))
    #expect(pane.lines.noteShown)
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
    pane.resize(CGSize(width: 3456, height: 2234), window: window)
    pane.show(display: studio)
    pane.resize(CGSize(width: 1920, height: 1200), window: window)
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
    pane.resize(CGSize(width: 2360, height: 1640), window: window)
    pane.end()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    pane.show(display: builtIn)
    #expect(told.all.isEmpty)
    pane.resize(CGSize(width: 2360, height: 1526), window: window)
    #expect(told.all == [Viewport(display: 1, width: 2360, height: 1526)])
  }

  @Test("the same shape again, as a reconnect shows it, is told at once at the stage's size")
  func sameShapeAtOnce() {
    let (pane, told) = paneTelling()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 2360, height: 1526), window: window)
    pane.newSession()
    pane.show(display: builtIn)
    #expect(told.all.count == 2)
  }

  @Test("away, the stage tells nothing as it is laid out, and back it tells the size it ended at")
  func awayHoldsTheViewport() {
    let (pane, told) = paneTelling()
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 2360, height: 1526), window: window)
    pane.away(true)
    pane.resize(CGSize(width: 1640, height: 1060), window: window)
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

  @Test("once the scene's hide step has run no layer of the stage shows a picture, at Fit or zoomed, until it is back")
  func hiddenStageShowsNoPicture() async throws {
    let (pane, _) = paneTelling()
    let canvas = CALayer()
    canvas.addSublayer(pane.metalLayer)
    pane.stills.lie(in: canvas)
    let whole = CGRect(x: 0, y: 0, width: 1180, height: 763)
    // At Fit, a new generation's still stands over the layer until its first picture is drawn.
    pane.stills.stand(try Self.still(), region: nil, over: pane.metalLayer)
    pane.stills.place({ _ in whole }, region: nil)
    #expect(Self.shown(in: canvas).count == 2)
    pane.hide(true)
    #expect(Self.shown(in: canvas).isEmpty)
    pane.hide(false)
    #expect(Self.shown(in: canvas).count == 2)
    // Zoomed, the Mac sends a part, and the last picture of the whole display stays under the layer.
    pane.stills.firstDrawn(in: pane.metalLayer)
    await eventually { Self.shown(in: canvas).count == 1 }
    pane.stills.place({ _ in whole }, region: Region(x: 0, y: 0, width: 1728, height: 1117))
    #expect(Self.shown(in: canvas).count == 2)
    pane.hide(true)
    #expect(Self.shown(in: canvas).isEmpty)
    // Hidden, the stills stay out of sight however the stage is laid out and whatever lands meanwhile.
    pane.stills.place({ _ in whole }, region: Region(x: 0, y: 0, width: 864, height: 558))
    pane.stills.stand(try Self.still(), region: nil, over: pane.metalLayer)
    #expect(Self.shown(in: canvas).isEmpty)
    // Back, the newer still of the whole display stands as the whole picture, over all of it.
    pane.hide(false)
    #expect(Self.shown(in: canvas).count == 2)
  }

  // The layers of the stage's picture's view in sight that hold a picture: the layer the pictures are drawn in, and
  // each still with one.
  private static func shown(in canvas: CALayer) -> [CALayer] {
    let layers = canvas.sublayers ?? []
    return layers.filter { !$0.isHidden && ($0 is CAMetalLayer || $0.contents != nil) }
  }

  // A small picture for a still.
  private static func still() throws -> CGImage {
    let context = try #require(
      CGContext(
        data: nil,
        width: 8,
        height: 8,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
      )
    )
    return try #require(context.makeImage())
  }

  // A pane whose visit has begun, and what it tells.
  private func paneTelling(clock: ManualClock = ManualClock()) -> (StagePane, Recorder<Viewport>) {
    let pane = quietPane(clock: clock)
    let told = Recorder<Viewport>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    return (pane, told)
  }

  @Test("with the keys row alone nothing lifts, wherever the person clicked")
  func noLiftWithTheRowAlone() {
    let pane = quietPane(clock: ManualClock())
    let room = PictureRoom(whole: CGSize(width: 1000, height: 625), row: 48)
    pane.show(display: studio)
    pane.room(room)
    let frame = PictureFit.frame(display: CGSize(width: 1920, height: 1200), in: room.fitting, top: true)
    pane.place(CGPoint(x: 10, y: frame.height), in: frame.size)
    #expect(pane.lift == .zero)
  }

  @Test("the card rises so the place clicked shows above a keyboard, and settles as the keyboard goes")
  func lift() {
    let pane = quietPane(clock: ManualClock())
    let whole = CGSize(width: 1000, height: 625)
    pane.show(display: studio)
    pane.room(PictureRoom(whole: whole, keyboard: 52))
    #expect(pane.lift == .zero)
    pane.place(CGPoint(x: 10, y: 600), in: whole)
    #expect(pane.lift == 600 - (625 - 52) + KeyboardLift.margin)
    pane.room(PictureRoom(whole: whole))
    #expect(pane.lift == .zero)
    pane.room(PictureRoom(whole: whole, keyboard: 52))
    pane.show(scale: .actual)
    #expect(pane.lift == .zero)
  }

  @Test("with a keyboard under the keys row the card keeps its fit above the row and rises clear of the row's top")
  func liftWithTheRowOnAKeyboard() {
    let pane = quietPane(clock: ManualClock())
    let room = PictureRoom(whole: CGSize(width: 1000, height: 700), row: 48, keyboard: 300)
    pane.show(display: studio)
    pane.room(room)
    let frame = PictureFit.frame(display: CGSize(width: 1920, height: 1200), in: room.fitting, top: true)
    pane.place(CGPoint(x: 10, y: frame.height), in: frame.size)
    #expect(pane.lift == frame.maxY - (700 - 300 - 48))
  }

  @Test("as the keys row comes, the size the stage ends at is told once, after the room has stayed as it is")
  func rowSettles() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let whole = CGSize(width: 1164, height: 736)
    pane.show(display: studio)
    pane.room(PictureRoom(whole: whole))
    pane.resize(CGSize(width: 2328, height: 1456), window: window)
    pane.room(PictureRoom(whole: whole, row: 48))
    pane.resize(CGSize(width: 2250, height: 1407), window: window)
    pane.resize(CGSize(width: 2176, height: 1360), window: window)
    await eventually { clock.sleeping == 1 }
    #expect(told.all == [Viewport(display: 2, width: 2328, height: 1456)])
    clock.advance(by: Motion.roomSettle)
    await eventually { told.all.count == 2 }
    #expect(told.all.last == Viewport(display: 2, width: 2176, height: 1360))
  }

  @Test("a keys row that comes where the picture only centres again, its size as it was, tells nothing")
  func rowWithRoomToSpare() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let whole = CGSize(width: 804, height: 1096)
    pane.show(display: studio)
    pane.room(PictureRoom(whole: whole))
    pane.resize(CGSize(width: 1608, height: 1005), window: window)
    pane.room(PictureRoom(whole: whole, row: 48))
    pane.resize(CGSize(width: 1608, height: 1005), window: window)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.roomSettle)
    await eventually { clock.sleeping == 0 }
    await settle(turns: 100)
    #expect(told.all == [Viewport(display: 2, width: 1608, height: 1005)])
  }

  @Test("a keys row that comes and goes again within the settle time tells nothing")
  func rowFlaps() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let whole = CGSize(width: 1164, height: 736)
    let half = Motion.roomSettle / 2
    pane.show(display: studio)
    pane.room(PictureRoom(whole: whole))
    pane.resize(CGSize(width: 2328, height: 1456), window: window)
    pane.room(PictureRoom(whole: whole, row: 48))
    pane.resize(CGSize(width: 2176, height: 1360), window: window)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: half)
    pane.room(PictureRoom(whole: whole))
    pane.resize(CGSize(width: 2328, height: 1456), window: window)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: half)
    await settle(turns: 100)
    #expect(clock.sleeping == 1)
    clock.advance(by: half)
    await eventually { clock.sleeping == 0 }
    await settle(turns: 100)
    #expect(told.all == [Viewport(display: 2, width: 2328, height: 1456)])
  }

  @Test("a turn tells one viewport once the stage has stayed at one size, and none while it turns")
  func turnSettles() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let upright = CGSize(width: 402, height: 874)
    let sideways = CGSize(width: 874, height: 402)
    pane.show(display: studio)
    pane.resize(CGSize(width: 1146, height: 716), window: upright)
    pane.resize(CGSize(width: 1866, height: 1166), window: sideways)
    pane.resize(CGSize(width: 1760, height: 1100), window: sideways)
    await eventually { clock.sleeping == 1 }
    #expect(told.all == [Viewport(display: 2, width: 1146, height: 716)])
    clock.advance(by: Motion.roomSettle)
    await eventually { told.all.count == 2 }
    #expect(told.all.last == Viewport(display: 2, width: 1760, height: 1100))
  }

  @Test("a turn back to the same size before the stage settles tells none")
  func turnBack() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let upright = CGSize(width: 402, height: 874)
    pane.show(display: studio)
    pane.resize(CGSize(width: 1146, height: 716), window: upright)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 874, height: 402))
    pane.resize(CGSize(width: 1146, height: 716), window: upright)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.roomSettle)
    await eventually { clock.sleeping == 0 }
    await settle(turns: 100)
    #expect(told.all == [Viewport(display: 2, width: 1146, height: 716)])
  }

  @Test("a fold to the outer display tells one viewport once the fold and the stage have stayed, none while it moves")
  func foldSettles() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    pane.show(display: studio)
    pane.folded(.open)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 669, height: 951))
    pane.folded(.closed)
    pane.folded(.closed)
    pane.resize(CGSize(width: 1146, height: 716), window: CGSize(width: 466, height: 678))
    await eventually { clock.sleeping == 1 }
    #expect(told.all == [Viewport(display: 2, width: 1866, height: 1166)])
    clock.advance(by: Motion.roomSettle)
    await eventually { told.all.count == 2 }
    #expect(told.all.last == Viewport(display: 2, width: 1146, height: 716))
  }

  @Test("a fold that comes back where it began, its size as it was, tells none")
  func hesitantFold() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    pane.show(display: studio)
    pane.folded(.open)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 951, height: 669))
    pane.folded(.half)
    pane.folded(.open)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: FoldHold.still)
    await eventually { clock.sleeping == 0 }
    await settle(turns: 100)
    #expect(told.all == [Viewport(display: 2, width: 1866, height: 1166)])
  }

  @Test("a stage laid out for the outer display before the hinge says closed tells one size, the one it ends at")
  func laidOutBeforeTheFold() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    pane.show(display: studio)
    pane.folded(.open)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 669, height: 951))
    pane.resize(CGSize(width: 1300, height: 812), window: CGSize(width: 466, height: 951))
    pane.folded(.closed)
    pane.resize(CGSize(width: 1146, height: 716), window: CGSize(width: 466, height: 678))
    await eventually { clock.sleeping == 1 }
    #expect(told.all == [Viewport(display: 2, width: 1866, height: 1166)])
    clock.advance(by: Motion.roomSettle)
    await eventually { told.all.count == 2 }
    await settle(turns: 100)
    #expect(told.all.dropFirst() == [Viewport(display: 2, width: 1146, height: 716)])
  }

  @Test("a stage laid out for the outer display long after the hinge said closed tells one size, the one it ends at")
  func laidOutLongAfterTheFold() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    pane.show(display: studio)
    pane.folded(.open)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 669, height: 951))
    pane.folded(.closed)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: FoldHold.still)
    await eventually { clock.sleeping == 0 }
    pane.resize(CGSize(width: 1300, height: 812), window: CGSize(width: 466, height: 951))
    pane.resize(CGSize(width: 1146, height: 716), window: CGSize(width: 466, height: 678))
    await eventually { clock.sleeping == 1 }
    #expect(told.all == [Viewport(display: 2, width: 1866, height: 1166)])
    clock.advance(by: Motion.roomSettle)
    await eventually { told.all.count == 2 }
    await settle(turns: 100)
    #expect(told.all.dropFirst() == [Viewport(display: 2, width: 1146, height: 716)])
  }

  @Test("a visit that ends while a fold holds leaves the next visit's size told once the hold ends")
  func visitEndsWhileAFoldHolds() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let window = CGSize(width: 669, height: 951)
    pane.show(display: studio)
    pane.folded(.open)
    pane.resize(CGSize(width: 1866, height: 1166), window: window)
    pane.folded(.closed)
    pane.end()
    pane.folded(nil)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    pane.show(display: studio)
    pane.resize(CGSize(width: 1866, height: 1166), window: window)
    await eventually { clock.sleeping == 1 }
    #expect(told.all.count == 1)
    clock.advance(by: FoldHold.still)
    await eventually { told.all.count == 2 }
    #expect(told.all.last == Viewport(display: 2, width: 1866, height: 1166))
  }

  @Test("a hinge that is no longer read while its fold holds lets the size the stage ends at go once the hold ends")
  func hingeGoesWhileAFoldHolds() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    let window = CGSize(width: 951, height: 669)
    pane.show(display: studio)
    pane.folded(.open)
    pane.resize(CGSize(width: 1866, height: 1166), window: window)
    pane.folded(.half)
    pane.folded(nil)
    pane.resize(CGSize(width: 1700, height: 1062), window: window)
    await eventually { clock.sleeping == 1 }
    #expect(told.all == [Viewport(display: 2, width: 1866, height: 1166)])
    clock.advance(by: Motion.roomSettle)
    await eventually { told.all.count == 2 }
    #expect(told.all.last == Viewport(display: 2, width: 1700, height: 1062))
  }

  @Test("a window resized by hand past square tells its size as the resizing ends, not a turn later")
  func resizedPastSquare() async {
    let clock = ManualClock()
    let (pane, told) = paneTelling(clock: clock)
    pane.show(display: studio)
    pane.resize(CGSize(width: 1146, height: 716), window: CGSize(width: 700, height: 900))
    pane.resizing(true)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 1000, height: 800))
    pane.resizing(false)
    #expect(told.all.last == Viewport(display: 2, width: 1866, height: 1166))
  }

  @Test("a resizing by hand whose end was never said holds nothing past the scene's return or the next visit")
  func resizingEndLost() {
    let (pane, told) = paneTelling(clock: ManualClock())
    pane.show(display: studio)
    pane.resize(CGSize(width: 1146, height: 716), window: CGSize(width: 900, height: 700))
    pane.resizing(true)
    pane.away(true)
    pane.away(false)
    pane.resize(CGSize(width: 1866, height: 1166), window: CGSize(width: 1000, height: 800))
    #expect(told.all.last == Viewport(display: 2, width: 1866, height: 1166))
    pane.resizing(true)
    pane.end()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: studio)
    pane.resize(CGSize(width: 1146, height: 716), window: CGSize(width: 900, height: 700))
    #expect(told.all.last == Viewport(display: 2, width: 1146, height: 716))
  }

  @Test("control first had upright with no room for the pad points by touch if roomy, as a trackpad if narrow")
  func pointingByRoom() {
    let pane = controllablePane()
    pane.room(PictureRoom(whole: CGSize(width: 700, height: 1000)))
    pane.draw(.studio(.controlling))
    pane.show(display: tall)
    #expect(pane.input.touchMode == .touch)
    pane.room(PictureRoom(whole: CGSize(width: 400, height: 560)))
    #expect(pane.input.touchMode == .touch)
    pane.end()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .trackpad)
  }

  @Test("a roomy window points as a trackpad either way up with a wide Mac's screen")
  func pointingEitherWay() {
    let pane = controllablePane()
    pane.room(PictureRoom(whole: CGSize(width: 820, height: 1180)))
    pane.draw(.studio(.controlling))
    pane.show(display: studio)
    #expect(pane.input.touchMode == .trackpad)
    pane.room(PictureRoom(whole: CGSize(width: 1180, height: 820)))
    #expect(pane.input.touchMode == .trackpad)
    pane.room(PictureRoom(whole: CGSize(width: 820, height: 1180)))
    #expect(pane.input.touchMode == .trackpad)
  }

  @Test("a roomy window points by touch upright where a tall Mac leaves no room for the pad and as a trackpad sideways")
  func pointingByTurn() {
    let pane = controllablePane()
    pane.room(PictureRoom(whole: CGSize(width: 820, height: 1180)))
    pane.draw(.studio(.controlling))
    pane.show(display: tall)
    #expect(pane.input.touchMode == .touch)
    pane.room(PictureRoom(whole: CGSize(width: 1180, height: 820)))
    #expect(pane.input.touchMode == .trackpad)
    pane.room(PictureRoom(whole: CGSize(width: 820, height: 1180)))
    #expect(pane.input.touchMode == .touch)
  }

  @Test("the person's pick for the Mac holds as the device turns")
  func pointingPickedTurns() {
    let pane = controllablePane(picked: .touch)
    pane.show(display: studio)
    pane.room(PictureRoom(whole: CGSize(width: 820, height: 1180)))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .touch)
    pane.room(PictureRoom(whole: CGSize(width: 1180, height: 820)))
    #expect(pane.input.touchMode == .touch)
  }

  @Test("the person's pick for the Mac wins over the room")
  func pointingPicked() {
    let pane = controllablePane(picked: .touch)
    pane.room(PictureRoom(whole: CGSize(width: 1000, height: 700)))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .touch)
  }

  @Test("a Mac with no pick points as Settings › Touch says, whatever the room")
  func pointingPreferred() {
    let pane = controllablePane(preferred: .touch)
    pane.room(PictureRoom(whole: CGSize(width: 1000, height: 700)))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .touch)
  }

  @Test("a way to point chosen in Settings during a visit applies as the visit is next drawn")
  func pointingChangedDuringVisit() {
    var preferred: TouchMode?
    let pane = controllablePane()
    pane.preferred = { preferred }
    pane.room(PictureRoom(whole: CGSize(width: 1000, height: 700)))
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .trackpad)
    preferred = .touch
    #expect(pane.input.touchMode == .trackpad)
    pane.draw(.studio(.controlling))
    #expect(pane.input.touchMode == .touch)
  }

  @Test("the gesture tip waits for the control note to fade, shows for as long, and is told as shown only then")
  func gestureTip() async {
    let clock = ManualClock()
    let pane = controllablePane(clock: clock)
    let shown = Recorder<Void>()
    pane.room(PictureRoom(whole: CGSize(width: 1000, height: 700)))
    pane.draw(.studio(.controlling))
    pane.showGestureTip { shown.record(()) }
    #expect(pane.lines.noteShown)
    #expect(!pane.lines.gestureTip)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.noteHold)
    await eventually { !pane.lines.noteShown && clock.sleeping == 1 }
    #expect(shown.all.isEmpty)
    clock.advance(by: Motion.noteGap)
    await eventually { pane.lines.gestureTip }
    #expect(shown.all.count == 1)
    pane.draw(.studio(.watching))
    #expect(!pane.lines.gestureTip)
  }

  @Test("a gesture tip cut short by watching before it shows is never told as shown")
  func gestureTipCutShort() async {
    let clock = ManualClock()
    let pane = controllablePane(clock: clock)
    let shown = Recorder<Void>()
    pane.room(PictureRoom(whole: CGSize(width: 1000, height: 700)))
    pane.draw(.studio(.controlling))
    pane.showGestureTip { shown.record(()) }
    pane.draw(.studio(.watching))
    clock.advance(by: Motion.noteHold + Motion.noteGap)
    await settle(turns: 100)
    #expect(!pane.lines.gestureTip)
    #expect(shown.all.isEmpty)
  }

  @Test("at Fit the keys row covers none of the stage, whose foot is the picture's own; at 100% it covers its foot")
  func rowCoversNothingAtFit() {
    let pane = quietPane(clock: ManualClock())
    pane.show(display: studio)
    pane.room(PictureRoom(whole: CGSize(width: 1000, height: 600), row: 48))
    #expect(pane.covered.top == .zero)
    #expect(pane.covered.bottom == .zero)
    pane.show(scale: .actual)
    #expect(pane.covered.bottom == 48)
  }

  @Test("at Fit only a keyboard that reaches the picture covers the stage's foot")
  func coveredStage() {
    let pane = quietPane(clock: ManualClock())
    let room = PictureRoom(whole: CGSize(width: 1000, height: 700), row: 48, keyboard: 100)
    pane.show(display: studio)
    pane.room(room)
    let frame = PictureFit.frame(display: CGSize(width: 1920, height: 1200), in: room.fitting, top: true)
    #expect(pane.lift == frame.minY.rounded(.down))
    #expect(pane.covered.top == .zero)
    #expect(pane.covered.bottom == frame.maxY - pane.lift - (700 - 100 - 48))
    pane.show(scale: .actual)
    #expect(pane.covered.bottom == 148)
  }

  @Test("at Fit a card risen past the room's top margin goes under the bar by as much as it rose past it")
  func coveredTop() throws {
    let pane = quietPane(clock: ManualClock())
    let room = PictureRoom(whole: CGSize(width: 1000, height: 700), keyboard: 300)
    pane.show(display: studio)
    pane.room(room)
    let frame = PictureFit.frame(display: CGSize(width: 1920, height: 1200), in: room.fitting, top: true)
    pane.place(CGPoint(x: 500, y: frame.height - 10), in: frame.size)
    try #require(pane.lift > frame.minY)
    #expect(pane.covered.top == pane.lift - frame.minY)
  }

  private func quietPane(clock: ManualClock) -> StagePane {
    StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
  }

  // A pane whose visit has begun, in a window that is key in an active scene, with the person's pick for the Mac.
  private func controllablePane(
    picked: TouchMode? = nil,
    preferred: TouchMode? = nil,
    clock: ManualClock = ManualClock()
  ) -> StagePane {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.picked = { picked }
    pane.preferred = { preferred }
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.input.keyChanged(true, for: pane)
    pane.input.activeChanged(true)
    return pane
  }
}
