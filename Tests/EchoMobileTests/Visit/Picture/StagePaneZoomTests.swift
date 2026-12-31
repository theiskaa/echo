import CoreGraphics
import CoreVideo
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneZoomTests {
  private let builtIn = DisplayInfo.retina14
  private let second = DisplayInfo.screen(2, width: 1920, height: 1080, scale: 1)
  // An upright phone's window and room.
  private let window = CGSize(width: 402, height: 874)
  private let room = PictureRoom(whole: CGSize(width: 386, height: 700))
  private let kept = KeptZoom(zoom: 1, middle: CGPoint(x: 0.25, y: 0.5))

  @Test("a visit opens laid out at the zoom kept for the display the Mac shows, telling the visit 100% once")
  func opensAtKeptZoom() {
    let (pane, _, zooms) = pane()
    pane.events.keptZoom = { $0 == 1 ? kept : nil }
    showBuiltIn(on: pane)
    #expect(pane.zoom == .zoomed(1))
    #expect(pane.middle == kept.middle)
    #expect(zooms.all.map(\.scale) == [.actual])
  }

  @Test("a room the picture fills never lets it stand smaller than the room, keeps no zoom for it, and leaves at Fit")
  func fillsTheRoom() throws {
    let (pane, _, _) = pane()
    var kept: [KeptZoom?] = []
    pane.events.keepZoom = { _, zoom in kept.append(zoom) }
    showBuiltIn(on: pane)
    let glass = PictureRoom(whole: window, fills: true)
    pane.room(glass)
    #expect(pane.restsFilling)
    pane.ask(.fit)
    #expect(pane.restsFilling)
    pane.room(PictureRoom(whole: CGSize(width: window.height, height: window.width), fills: true))
    #expect(pane.restsFilling)
    pane.keep()
    #expect(kept.last == .some(nil))
    pane.room(room)
    #expect(pane.zoom == .fit)
  }

  @Test("a picture that fills the room covers all of it at every zoom, also where fingers point as on a trackpad")
  func fillsAtEveryZoom() throws {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    let glass = CGSize(width: 466, height: 678)
    pane.room(PictureRoom(whole: glass, deck: true, fills: true))
    let fit = try #require(pane.fit)
    for mode in [TouchMode.trackpad, .touch] {
      pane.input.touchMode = mode
      for zoom in [fit, 1, 2] {
        let stands = try #require(pane.stands(at: .zoomed(zoom)))
        #expect(stands.frame == CGRect(origin: .zero, size: glass))
        #expect(stands.shown == glass)
      }
      #expect(pane.zoomedPad == nil)
    }
  }

  @Test("typing in full screen and leaving it there goes back to Fit with the keyboard, not to what filled the glass")
  func typedInFullScreen() throws {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    pane.input.show(.controlling)
    pane.room(PictureRoom(whole: CGSize(width: 466, height: 678), fills: true))
    pane.input.typing = true
    #expect(pane.zoom == .zoomed(1) && pane.ownScale == .fit)
    pane.room(room)
    pane.input.keyboardHidden()
    #expect(pane.zoom == .fit)
  }

  @Test("full screen opens where the person works, not where it was left, and a hair past filling it still only fills")
  func opensWhereTheyWork() throws {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    let glass = PictureRoom(whole: CGSize(width: 466, height: 678), fills: true)
    pane.room(glass)
    let fit = try #require(pane.fit)
    pane.take(.zoomed(fit * 1.001), middle: CGPoint(x: 0.8, y: 0.5))
    #expect(pane.restsFilling)
    pane.room(room)
    #expect(pane.zoom == .fit)
    pane.place(CGPoint(x: 10, y: 50), in: CGSize(width: 100, height: 100))
    pane.room(glass)
    #expect(pane.middle == CGPoint(x: 0.1, y: 0.5))
  }

  @Test("folding the device as a tall display is zoomed tells the stage to stand it past the fold")
  func foldedWhileZoomed() {
    let (pane, _, _) = pane()
    pane.events.keptZoom = { _ in kept }
    let tall = DisplayInfo.screen(1, width: 900, height: 1600, scale: 1)
    var folded = PictureRoom(whole: CGSize(width: 935, height: 553))
    pane.room(folded)
    pane.show(display: tall)
    #expect(pane.zoom == .zoomed(1))
    #expect(pane.lead == 0.5)
    folded.foldDown = 447.5...487.5
    pane.room(folded)
    #expect(pane.lead == folded.lead(display: CGSize(width: 900, height: 1600)))
    #expect(pane.lead > 0.5)
  }

  @Test("a window is on the glass only while its own display shows, so a tile never flies from another's picture")
  func windowOnGlass() {
    let (pane, _, _) = pane()
    let place = CGRect(x: 0.25, y: 0, width: 0.5, height: 0.5)
    pane.stage.onGlass = { $0 }
    showBuiltIn(on: pane)
    #expect(pane.onGlass(window: place, on: builtIn.id) == place)
    #expect(pane.onGlass(window: place, on: second.id) == nil)
  }

  @Test("a kept zoom for a display the Mac didn't list opens at Fit")
  func goneDisplayOpensAtFit() {
    let (pane, _, zooms) = pane()
    pane.events.keptZoom = { $0 == 2 ? kept : nil }
    showBuiltIn(on: pane)
    #expect(pane.zoom == .fit)
    #expect(zooms.all.map(\.scale) == [.fit])
  }

  @Test("the viewport carries the part that shows once a zoom is let go")
  func askedOnceLetGo() throws {
    let (pane, told, _) = pane()
    showBuiltIn(on: pane)
    pane.resize(CGSize(width: 1158, height: 752), window: window)
    #expect(told.all.last?.region == nil)
    pane.shows(CGRect(x: 0.3, y: 0.2, width: 0.27, height: 0.6), pixels: CGSize(width: 4536, height: 2946), zoom: 1)
    let asked = try #require(told.all.last)
    #expect(asked.region != nil)
    #expect(asked.width < 4536)
  }

  @Test("a zoom resting at 100% from 90% in the middle asks the Mac for 100%'s pixels, not 90%'s")
  func actualFromNearAsksOwnPixels() throws {
    let (pane, told, _) = pane()
    showBuiltIn(on: pane)
    pane.resize(CGSize(width: 1158, height: 752), window: window)
    // A 2x iPad's room, in the middle of the display.
    for (zoom, pixels) in [(CGFloat(0.9), CGSize(width: 2722, height: 1768)), (1, CGSize(width: 3024, height: 1964))] {
      let size = CGSize(width: 2360 / (3024 * zoom), height: 1640 / (1964 * zoom))
      let middle = CGRect(x: 0.5 - size.width / 2, y: 0.5 - size.height / 2, width: size.width, height: size.height)
      pane.shows(middle, pixels: pixels, zoom: zoom)
    }
    let asked = try #require(told.all.last)
    let share = asked.region.map { CGFloat(Pointer.share($0.width)) } ?? 1
    #expect(abs(CGFloat(asked.width) - 3024 * share) <= RegionAsk.rounding)
  }

  @Test("a slow pinch asks the Mac once, before the fingers lift, for what shows at the zoom it reaches, a fast none")
  func slowPinchAsksAhead() throws {
    var asks: [Int] = []
    for speed in [CGFloat(0.3), 2.5] {
      let clock = ManualClock()
      let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
      let told = Recorder<Viewport>()
      var events = StageEvents.none
      events.resized = { told.record($0) }
      pane.events = events
      preparePinch(on: pane)
      let asked = told.all.count
      pinch(pane, speed: speed, clock: clock)
      asks.append(told.all.count - asked)
    }
    #expect(asks == [1, 0])
  }

  @Test("once a slow pinch asked ahead, its moves read nothing ahead and wait for no pause")
  func askedPinchWaitsNoMore() throws {
    let clock = ManualClock()
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    preparePinch(on: pane)
    var read = 0
    pinch(pane, speed: 0.3, clock: clock) { read += 1 }
    try #require(pane.pinchAsk.asked)
    let before = read
    pane.pinched(to: 0.9) { _ in
      read += 1
      return nil
    }
    #expect(read == before)
    #expect(pane.pinchPause == nil)
  }

  @Test("a zoom a hair off 100%, as a settle on it may rest, reads as 100% and not between")
  func nearActualIsActual() {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    pane.zoomed(to: .zoomed(1.001), middle: CGPoint(x: 0.5, y: 0.5))
    #expect(pane.zoom == .zoomed(1.001))
    #expect(!pane.zoomStanding.between)
  }

  @Test("taking control at a zoom changes nothing that shows")
  func controlKeepsTheZoom() {
    let (pane, _, _) = pane()
    pane.events.keptZoom = { _ in kept }
    showBuiltIn(on: pane)
    pane.draw(.studio(.watching))
    pane.draw(.studio(.controlling))
    #expect(pane.zoom == .zoomed(1))
    #expect(pane.middle == kept.middle)
  }

  @Test("a new generation stands the layer over its part before it draws, at its own pixels")
  func generationPlaced() async {
    let (pane, _, _) = pane()
    let placed = Recorder<Region?>()
    pane.stage.placed = { placed.record(pane.region) }
    let part = Region(x: 100, y: 100, width: 9000, height: 9000)
    await pane.started(StreamStarted(generation: 2, display: 1, width: 900, height: 600, region: part))
    #expect(placed.all.last == part)
    #expect(pane.pictures == CGSize(width: 900, height: 600))
  }

  @Test("a still of the last picture stands where its own generation showed it, and none of an unknown generation")
  func stillStandsWhereItShowed() async throws {
    let (pane, _, _) = pane()
    let image = try #require(CGImage.pixel())
    let first = Region(x: 100, y: 100, width: 9000, height: 9000)
    let second = Region(x: 2000, y: 100, width: 9000, height: 9000)
    pane.drawn.drew(image, PictureTag(generation: 7, frame: 1, qp: 22))
    await pane.started(StreamStarted(generation: 8, display: 1, width: 900, height: 600, region: first))
    #expect(pane.stills.cover.before == nil)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await pane.started(StreamStarted(generation: 9, display: 1, width: 900, height: 600, region: second))
    #expect(pane.stills.cover.before?.region == first)
  }

  @Test("a decoded picture, as a device draws one, stands as a still where it showed as the next generation starts")
  func decodedStillStands() async throws {
    let (pane, _, _) = pane()
    let part = Region(x: 100, y: 100, width: 9000, height: 9000)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 900, height: 600, region: part))
    var decoded: CVPixelBuffer?
    CVPixelBufferCreate(nil, 900, 600, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, nil, &decoded)
    pane.drawn.drew(try #require(decoded), PictureTag(generation: 8, frame: 1, qp: 22))
    await pane.started(StreamStarted(generation: 9, display: 1, width: 900, height: 600))
    #expect(pane.stills.cover.before?.region == part)
  }

  @Test("a picture of the display before, drawn late, never stands as a still over the display switched to")
  func stillOfDisplayBeforeNeverStands() async throws {
    let (pane, _, _) = pane()
    let image = try #require(CGImage.pixel())
    let part = Region(x: 100, y: 100, width: 9000, height: 9000)
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 900, height: 600, region: part))
    pane.show(display: second)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await pane.started(StreamStarted(generation: 9, display: 2, width: 1920, height: 1080))
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await pane.started(StreamStarted(generation: 10, display: 2, width: 1920, height: 1080))
    #expect(pane.stills.cover.before == nil)
  }

  @Test("a still of a generation started before a display switch never stands over the display switched to")
  func stillOfStartBeforeSwitchNeverStands() async throws {
    let (pane, _, _) = pane()
    let image = try #require(CGImage.pixel())
    pane.show(display: builtIn)
    pane.show(display: second)
    // A start of the display before, as the switch overtook it.
    await pane.started(StreamStarted(generation: 8, display: 1, width: 900, height: 600))
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await pane.started(StreamStarted(generation: 9, display: 2, width: 1920, height: 1080))
    #expect(pane.stills.cover.before == nil)
  }

  @Test("a visit that carries on keeps its stills only until the new session's first picture shows fully")
  func carriedOnVisitCarriesStills() throws {
    let (pane, _, _) = pane()
    #expect(!pane.stills.cover.carried)
    let image = try #require(CGImage.pixel())
    pane.stills.stand(image, region: nil, over: pane.metalLayer)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    #expect(pane.stills.cover.carried)
  }

  @Test("leaving keeps the zoom for the display shown, a display switched from keeps its own, and Fit forgets it")
  func keptAsItLeaves() {
    let (pane, _, _) = pane()
    let keeps = Recorder<String>()
    pane.events.keepZoom = { display, zoom in keeps.record("\(display) \(zoom.map { "\($0.zoom)" } ?? "Fit")") }
    showBuiltIn(on: pane)
    pane.zoomed(to: .zoomed(1.5), middle: CGPoint(x: 0.5, y: 0.5))
    pane.show(display: second)
    pane.end()
    #expect(keeps.all == ["1 1.5", "2 Fit"])
  }

  @Test("Fit and 100% from the bar go to the stage's settle where a stage shows the picture, else at once")
  func barZoomSettles() {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    let asked = Recorder<PictureZoom>()
    pane.stage.zoom = { zoom, _, _ in
      asked.record(zoom)
      return .zooms
    }
    pane.show(scale: .actual)
    #expect(asked.all == [.zoomed(1)])
    #expect(pane.zoom == .fit)
    pane.stage.zoom = { _, _, _ in .noStage }
    pane.show(scale: .actual)
    #expect(pane.zoom == .zoomed(1))
  }

  @Test("Fit or 100% asked while fingers hold the stage's zoom is let go, never taken under them nor once they lift")
  func askLetGoUnderFingers() {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    let asked = Recorder<PictureZoom>()
    pane.stage.zoom = { zoom, _, _ in
      asked.record(zoom)
      return .held
    }
    pane.ask(.actual)
    pane.step(in: true)
    #expect(asked.all == [.zoomed(1), .zoomed(0.5)])
    #expect(pane.zoom == .fit)
  }

  @Test("a scale the visit asks for while fingers hold the stage's zoom is answered with the scale that shows")
  func heldScaleIsToldBack() {
    let (pane, _, zooms) = pane()
    showBuiltIn(on: pane)
    pane.stage.zoom = { _, _, _ in .held }
    pane.show(scale: .actual)
    #expect(zooms.all.last?.scale == .fit)
    #expect(pane.zoom == .fit)
  }

  @Test("the person's 100% zooms there from any zoom, while the visit's own 100% keeps a zoom past Fit")
  func actualFromAnyZoom() {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    pane.zoomed(to: .zoomed(1.5), middle: CGPoint(x: 0.5, y: 0.5))
    pane.show(scale: .actual)
    #expect(pane.zoom == .zoomed(1.5))
    pane.ask(.actual)
    #expect(pane.zoom == .zoomed(1))
    pane.ask(.fit)
    #expect(pane.zoom == .fit)
  }

  @Test("a display switch, or a resume, still tells the Mac its new display at the size last asked")
  func switchTellsTheDisplay() {
    let (pane, told, _) = pane()
    showBuiltIn(on: pane)
    pane.resize(CGSize(width: 1158, height: 752), window: window)
    var other = builtIn
    other.id = 3
    pane.show(display: other)
    #expect(told.all.last?.display == 3)
    #expect(told.all.last?.width == 1158)
  }

  @Test("a pause and a resume keep the zoom, which a new visit's first display would reload")
  func resumeKeepsTheZoom() {
    let (pane, _, _) = pane()
    pane.events.keptZoom = { _ in nil }
    showBuiltIn(on: pane)
    pane.zoomed(to: .zoomed(1.5), middle: kept.middle)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: builtIn)
    #expect(pane.zoom == .zoomed(1.5))
  }

  @Test("a kept zoom at or under Fit opens at Fit, and a turn to a room whose Fit passes the zoom goes to Fit")
  func keptUnderFit() {
    let (pane, _, _) = pane()
    pane.events.keptZoom = { _ in KeptZoom(zoom: 0.1, middle: .zero) }
    showBuiltIn(on: pane)
    #expect(pane.zoom == .fit)
    pane.zoomed(to: .zoomed(0.3), middle: kept.middle)
    pane.room(PictureRoom(whole: CGSize(width: 874, height: 360)))
    #expect(pane.zoom == .fit)
  }

  @Test(
    "at Fit the picture stands at the top over a deck, else centred with the row; past it in Touch, all above the row"
  )
  func stands() throws {
    let (pane, _, _) = pane()
    let room = PictureRoom(whole: CGSize(width: 386, height: 700), row: 48, deck: true)
    pane.room(room)
    pane.show(display: builtIn)
    pane.pick(.touch)
    let fit = try #require(pane.stands(at: .fit))
    #expect(fit.frame.minY == 0)
    #expect(fit.frame.height < 700)
    let zoomed = try #require(pane.stands(at: .zoomed(1)))
    #expect(zoomed.frame == CGRect(origin: .zero, size: room.fitting))
    #expect(zoomed.shown == room.fitting)
    let open = PictureRoom(whole: CGSize(width: 386, height: 700), row: 48)
    pane.room(open)
    let centred = try #require(pane.stands(at: .fit))
    #expect(centred.frame == open.fitted(display: try #require(pane.shape)))
    #expect(centred.frame.minY > 0)
  }

  @Test("in Trackpad mode past Fit the picture stands above the pad, which stays, and the foot covers none of it")
  func standsOverPad() throws {
    let (pane, _, _) = pane()
    let room = PictureRoom(whole: CGSize(width: 386, height: 700), row: 48)
    pane.room(room)
    pane.show(display: builtIn)
    pane.input.show(.controlling)
    pane.pick(.trackpad)
    #expect(pane.input.roomIsTrackpad)
    let fit = try #require(pane.fit)
    let split = try #require(PadRoom.split(in: room.fitting, display: pane.shape ?? .zero, zoom: 3))
    let zoomed = try #require(pane.stands(at: .zoomed(fit * 3)))
    #expect(zoomed.frame == split.picture)
    #expect(zoomed.shown == split.picture.size)
    pane.take(.zoomed(fit * 3), middle: nil)
    #expect(pane.covered.bottom == 0)
    pane.pick(.touch)
    #expect(pane.stands(at: .zoomed(fit * 3))?.frame.size == room.fitting)
    #expect(pane.covered.bottom == 0)
  }

  @Test(
    "in Trackpad mode, watching and controlling stand the picture and the pad alike, so taking control moves nothing"
  )
  func watchingStandsAsControlling() throws {
    let (pane, _, _) = pane()
    pane.room(PictureRoom(whole: CGSize(width: 386, height: 700), row: 48, deck: true))
    pane.show(display: builtIn)
    pane.pick(.trackpad)
    let fit = try #require(pane.fit)
    let stood = [ViewerMode.controlling, .watching, .controlling, .watching]
      .map { mode in
        pane.input.show(mode)
        return [
          pane.stands(at: .fit)?.frame, pane.stands(at: .zoomed(fit * 3))?.frame, pane.padSplit(at: fit * 3)?.pad,
        ]
      }
    #expect(stood.allSatisfy { $0 == stood[0] })
    #expect(pane.input.roomIsTrackpad)
  }

  @Test("a finger resting a moment in a pan is told, and one that moves on is not until it rests")
  func fingerRests() async {
    let clock = ManualClock()
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    let rests = Recorder<Int>()
    pane.stage.rested = { rests.record(1) }
    pane.panMoved()
    pane.panMoved()
    await eventually { clock.sleeping == 1 }
    clock.advance(by: Motion.fingerRest)
    await eventually { rests.all.count == 1 }
    #expect(rests.all.count == 1)
  }

  @Test("a finger that moves on during the wait is told once it has rested a whole moment since its last move")
  func fingerRestsSinceLastMove() async {
    let clock = ManualClock()
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    let rests = Recorder<Int>()
    pane.stage.rested = { rests.record(1) }
    let half = Motion.fingerRest / 2
    pane.panMoved()
    await eventually { clock.sleeping == 1 }
    clock.advance(by: half)
    pane.panMoved()
    clock.advance(by: half)
    await eventually { clock.sleeping == 1 }
    #expect(rests.all.isEmpty)
    clock.advance(by: half)
    await eventually { rests.all.count == 1 }
    #expect(rests.all.count == 1)
  }

  @Test("zoom in steps from Fit, and neither Fit nor 100% is chosen between them")
  func steps() {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    #expect(!pane.zoomStanding.between)
    pane.step(in: true)
    #expect(pane.zoom == .zoomed(0.5))
    #expect(pane.zoomStanding.between)
    pane.step(in: true)
    pane.step(in: true)
    #expect(pane.zoom == .zoomed(1))
    #expect(!pane.zoomStanding.between)
  }

  private func preparePinch(on pane: StagePane) {
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    showBuiltIn(on: pane)
    pane.resize(CGSize(width: 1158, height: 752), window: window)
    pane.shows(nil, pixels: CGSize(width: 1512, height: 982), zoom: nil)
  }

  private func pinch(_ pane: StagePane, speed: CGFloat, clock: ManualClock, onRead: @escaping () -> Void = {}) {
    pane.pinchBegins()
    for step in 1...90 {
      clock.advance(by: .milliseconds(16))
      let zoom = 0.5 * exp(speed * CGFloat(step) / 60)
      pane.pinched(to: zoom) { value in
        onRead()
        let size = CGSize(width: 0.5 / value, height: 0.5 / value)
        let part = CGRect(x: 0.5 - size.width / 2, y: 0.5 - size.height / 2, width: size.width, height: size.height)
        return (part, CGSize(width: min(3024 * value, 3024), height: min(1964 * value, 1964)))
      }
    }
  }

  @Test("a window on another display zooms to it as that display comes on, once, in place of the zoom kept there")
  func windowOnAnotherDisplay() {
    let (pane, _, _) = pane()
    pane.input.touchMode = .trackpad
    pane.input.show(.controlling)
    pane.events.keptZoom = { _ in kept }
    showBuiltIn(on: pane)
    let window = CGRect(x: 0.5, y: 0.5, width: 0.25, height: 0.25)
    pane.show(window: 7, listed: window, on: 2)
    #expect(pane.middle == kept.middle)
    pane.show(display: second)
    #expect(pane.middle == CGPoint(x: 0.625, y: 0.625))
    #expect(pane.zoom != .zoomed(kept.zoom))
    #expect(pane.input.pointerPoint(in: CGSize(width: 1, height: 1)) == CGPoint(x: 0.625, y: 0.625))
    pane.show(display: builtIn)
    pane.show(display: second)
    #expect(pane.middle == kept.middle)
  }

  @Test("a window waited for on a display is let go once another display comes on")
  func windowLetGo() {
    let (pane, _, _) = pane()
    showBuiltIn(on: pane)
    pane.show(window: 7, listed: CGRect(x: 0.5, y: 0.5, width: 0.25, height: 0.25), on: 9)
    pane.show(display: second)
    pane.show(display: .screen(9, width: 1920, height: 1080, scale: 1))
    #expect(pane.zoom == .fit)
  }

  private func showBuiltIn(on pane: StagePane) {
    pane.room(room)
    pane.show(display: builtIn)
  }

  // A pane whose visit has begun, recording what it tells the Mac and where it tells the visit the zoom stands.
  private func pane() -> (StagePane, Recorder<Viewport>, Recorder<ZoomStanding>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
    let told = Recorder<Viewport>()
    let zooms = Recorder<ZoomStanding>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    events.zoomed = { zooms.record($0) }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    return (pane, told, zooms)
  }
}
