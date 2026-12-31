import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneSwitchTests {
  private let builtIn = DisplayInfo.retina14
  // Another display of the built-in one's size.
  private let twin = DisplayInfo.screen(2, width: 1512, height: 982)
  private let room = PictureRoom(whole: CGSize(width: 386, height: 700))

  @Test("a switch to another display hides the picture of the one before until the new one's first picture draws")
  func switchHidesTheDisplayBefore() async throws {
    let (pane, _, _) = pane()
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    pane.stills.firstDrawn(in: pane.metalLayer)
    pane.stills.stand(CGImage.pixel(), region: nil, over: pane.metalLayer)
    pane.show(display: twin)
    #expect(pane.stills.cover.live == .hidden)
    #expect(pane.stills.cover.whole == nil)
    #expect(pane.stills.cover.before == nil)
    await pane.started(StreamStarted(generation: 9, display: 2, width: 1158, height: 752))
    #expect(pane.stills.cover.live == .hidden)
  }

  @Test("a first picture told late for a generation of the display before never shows the picture after a switch")
  func lateFirstPictureNeverShows() async throws {
    let told = HeldTells()
    let (pane, _, _) = pane(telling: told)
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    // Drawn on the render queue just before the switch: what it tells reaches the main actor only after.
    pane.drawn.drew(try #require(CGImage.pixel()), PictureTag(generation: 8, frame: 1, qp: 22))
    #expect(told.count == 1)
    pane.show(display: twin)
    told.deliver()
    #expect(pane.metalLayer.opacity == 0)
    #expect(pane.stills.cover.live == .hidden)
  }

  @Test("a first picture told only after the Mac started the next generation opens nothing, and that one's first does")
  func firstPictureOfAGenerationGoneOpensNothing() async throws {
    let told = HeldTells()
    let (pane, _, _) = pane(telling: told)
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(CGImage.pixel())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    #expect(told.count == 1)
    await pane.started(StreamStarted(generation: 9, display: 1, width: 1158, height: 752))
    told.deliver()
    #expect(pane.metalLayer.opacity == 0)
    pane.drawn.drew(image, PictureTag(generation: 9, frame: 1, qp: 22))
    #expect(told.count == 1)
    told.deliver()
    #expect(pane.metalLayer.opacity == 1)
  }

  @Test("a start of a display other than the one shown is not placed, so its pictures never go")
  func otherDisplayNotPlaced() async {
    let (pane, _, _) = pane()
    pane.show(display: builtIn)
    pane.show(display: twin)
    #expect(await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752)) == false)
    #expect(await pane.started(StreamStarted(generation: 9, display: 2, width: 1158, height: 752)))
  }

  @Test("the pointer and presses wait from a display switch until the display switched to shows its first picture")
  func positionsWaitForTheDisplay() async throws {
    let sent = Recorder<InputMessage>()
    let (pane, _, _) = pane(sending: sent)
    pane.input.show(.controlling)
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let picture = CGSize(width: 386, height: 250)
    pane.input.move(to: CGPoint(x: 10, y: 10), in: picture)
    #expect(sent.all.count == 1)
    pane.show(display: twin)
    pane.input.move(to: CGPoint(x: 20, y: 20), in: picture)
    #expect(sent.all.count == 1)
    await pane.started(StreamStarted(generation: 9, display: 2, width: 1158, height: 752))
    pane.input.move(to: CGPoint(x: 25, y: 25), in: picture)
    #expect(sent.all.count == 1)
    pane.drawn.drew(try #require(CGImage.pixel()), PictureTag(generation: 9, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    pane.input.move(to: CGPoint(x: 30, y: 30), in: picture)
    #expect(sent.all.count == 2)
  }

  @Test("the pointer and presses wait from a new size of the display shown until its next picture shows")
  func positionsWaitForANewSize() async throws {
    let sent = Recorder<InputMessage>()
    let (pane, _, _) = pane(sending: sent)
    pane.input.show(.controlling)
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    let image = try #require(CGImage.pixel())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    let picture = CGSize(width: 386, height: 250)
    let scaled = DisplayInfo(id: 1, name: "", pixelWidth: 2016, pixelHeight: 1309, pointWidth: 1008, pointHeight: 655)
    pane.show(display: scaled)
    pane.input.move(to: CGPoint(x: 10, y: 10), in: picture)
    #expect(sent.all.isEmpty)
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 2, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    pane.input.move(to: CGPoint(x: 20, y: 20), in: picture)
    #expect(sent.all.count == 1)
  }

  @Test("a new size of the display shown, told before its first picture is placed, keeps the one on its way out")
  func newSizeBeforeTheFirstPlacing() async {
    let (pane, _, _) = pane(sending: Recorder<InputMessage>())
    pane.show(display: builtIn)
    // Unstructured: awaited below; it runs at once until it fetches the still, off the main actor.
    let placed = Task.immediate {
      await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    }
    pane.show(
      display: DisplayInfo(id: 1, name: "", pixelWidth: 2016, pixelHeight: 1309, pointWidth: 1008, pointHeight: 655)
    )
    #expect(await !placed.value)
  }

  @Test("a picture of the display shown, drawn after the Mac started another, opens nothing")
  func pictureAfterOtherStartOpensNothing() async throws {
    let sent = Recorder<InputMessage>()
    let told = HeldTells()
    let (pane, _, _) = pane(sending: sent, telling: told)
    pane.input.show(.controlling)
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    await pane.started(StreamStarted(generation: 9, display: 2, width: 1158, height: 752))
    let image = try #require(CGImage.pixel())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    told.deliver()
    pane.input.move(to: CGPoint(x: 10, y: 10), in: CGSize(width: 386, height: 250))
    #expect(sent.all.isEmpty)
    #expect(pane.input.fence.awaits)
  }

  @Test("a start of another display than the one shown holds the pointer and presses again until the Mac shows it")
  func otherDisplayStartFencesAgain() async throws {
    let sent = Recorder<InputMessage>()
    let (pane, _, _) = pane(sending: sent)
    pane.input.show(.controlling)
    pane.show(display: builtIn)
    pane.show(display: twin)
    await pane.started(StreamStarted(generation: 8, display: 2, width: 1158, height: 752))
    let image = try #require(CGImage.pixel())
    pane.drawn.drew(image, PictureTag(generation: 8, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    let picture = CGSize(width: 386, height: 250)
    pane.input.move(to: CGPoint(x: 10, y: 10), in: picture)
    #expect(sent.all.count == 1)
    await pane.started(StreamStarted(generation: 9, display: 1, width: 1158, height: 752))
    pane.input.move(to: CGPoint(x: 20, y: 20), in: picture)
    #expect(sent.all.count == 1)
    await pane.started(StreamStarted(generation: 10, display: 2, width: 1158, height: 752))
    pane.drawn.drew(image, PictureTag(generation: 10, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    pane.input.move(to: CGPoint(x: 30, y: 30), in: picture)
    #expect(sent.all.count == 2)
  }

  @Test("a new session's first picture of another display shows after a later generation of the session before")
  func newSessionNumbersAfresh() async throws {
    let (pane, _, _) = pane()
    let image = try #require(CGImage.pixel())
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 5, display: 1, width: 1158, height: 752))
    pane.drawn.drew(image, PictureTag(generation: 5, frame: 1, qp: 22))
    await eventually { pane.metalLayer.opacity == 1 }
    // A reconnect: the session's gate stands, then its first ask comes.
    VisitSurface.stage(pane).sessionPictures?()
    pane.newSession()
    pane.show(display: twin)
    await pane.started(StreamStarted(generation: 1, display: 2, width: 1158, height: 752))
    pane.drawn.drew(image, PictureTag(generation: 1, frame: 1, qp: 22))
    #expect(pane.drawn.last().generation == 1)
    await eventually { pane.metalLayer.opacity == 1 }
  }

  @Test("a session's asks, told twice as its displays come, never number its pictures afresh again")
  func asksKeepSession() {
    let (pane, _, _) = pane()
    let session = pane.drawn.session
    pane.newSession()
    pane.newSession()
    #expect(pane.drawn.session == session)
  }

  @Test("after a reconnect a still stands where its own session's generation showed, not the new one of that number")
  func stillOfSessionBefore() async throws {
    let (pane, _, _) = pane()
    let left = try #require(Region(x: 1000, y: 1000, width: 20000, height: 20000))
    let right = try #require(Region(x: 40000, y: 1000, width: 20000, height: 20000))
    let middle = try #require(Region(x: 20000, y: 1000, width: 20000, height: 20000))
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 1, display: 1, width: 1158, height: 752, region: left))
    pane.drawn.drew(try #require(CGImage.pixel()), PictureTag(generation: 1, frame: 1, qp: 22))
    VisitSurface.stage(pane).sessionPictures?()
    pane.newSession()
    await pane.started(StreamStarted(generation: 1, display: 1, width: 1158, height: 752, region: right))
    await pane.started(StreamStarted(generation: 2, display: 1, width: 1158, height: 752, region: middle))
    #expect(pane.stills.cover.before?.region == left)
  }

  @Test("a switch tells the Mac one viewport, once the stage has laid out at the display switched to")
  func switchTellsOnce() async throws {
    let (pane, told, _) = pane()
    pane.stage.switched = { true }
    pane.events.keptZoom = { $0 == 2 ? KeptZoom(zoom: 1, middle: CGPoint(x: 0.8, y: 0.8)) : nil }
    pane.room(room)
    pane.show(display: builtIn)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 402, height: 874))
    let before = told.all.count
    pane.zoomed(to: .zoomed(1), middle: CGPoint(x: 0.2, y: 0.2))
    pane.show(display: twin)
    #expect(told.all.count == before)
    let part = CGRect(x: 0.66, y: 0.5, width: 0.26, height: 0.7)
    pane.resize(CGSize(width: 4536, height: 2946), window: CGSize(width: 402, height: 874), shown: part)
    #expect(told.all.count == before + 1)
    let asked = try #require(told.all.last)
    #expect(asked.display == 2)
    #expect(asked.region != nil)
  }

  @Test("a new size of the display shown lets go of its stills and hides its picture, so none stretches over it")
  func resizedDisplayDropsItsStills() async throws {
    let (pane, _, _) = pane()
    pane.show(display: builtIn)
    await pane.started(StreamStarted(generation: 8, display: 1, width: 1158, height: 752))
    pane.stills.firstDrawn(in: pane.metalLayer)
    pane.stills.stand(CGImage.pixel(), region: nil, over: pane.metalLayer)
    pane.stills.firstDrawn(in: pane.metalLayer)
    pane.drawn.drew(try #require(CGImage.pixel()), PictureTag(generation: 8, frame: 1, qp: 22))
    let wider = DisplayInfo.retina16
    pane.show(display: wider)
    #expect(pane.stills.cover.live == .hidden)
    #expect(pane.metalLayer.opacity == 0)
    #expect(pane.stills.cover.whole == nil)
    #expect(pane.stills.cover.before == nil)
    #expect(pane.drawn.last().generation == nil)
  }

  // A pane over a visit, telling what it asks of the Mac, where its zoom stands, and the input it sends; what a
  // picture drawn tells reaches it at once, or as the test delivers it from `told`.
  private func pane(
    sending sent: Recorder<InputMessage> = Recorder(),
    telling told: HeldTells? = nil
  ) -> (StagePane, Recorder<Viewport>, Recorder<ZoomStanding>) {
    let pane = StagePane(
      clipboard: MobileClipboard(.empty),
      choice: { KeyboardChoice() },
      clock: ManualClock(),
      drawn: told.map { DrawnPicture(tell: $0.hold) } ?? DrawnPicture()
    )
    let told = Recorder<Viewport>()
    let zooms = Recorder<ZoomStanding>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    events.zoomed = { zooms.record($0) }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { sent.record($0) }))
    pane.newSession()
    return (pane, told, zooms)
  }
}
