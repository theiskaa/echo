import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

/// How the stage's pane lets its still go and makes it again as its visit, scene and display change.
@MainActor
struct StagePaneStillTests {
  // The picture's place in a phone's card, at three pixels a point.
  private let tile = CGSize(width: 288, height: 180)
  @Test("the still goes as the visit ends")
  func goesWithVisit() async throws {
    let pane = try await paneShowing(ManualClock())
    pane.end()
    #expect(pane.still.layer.contents == nil)
    await settle()
    #expect(pane.still.layer.contents == nil)
  }

  @Test("the still's layer is empty once the scene's hide step has run")
  func emptyOnceHidden() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.hide(true)
    #expect(pane.still.layer.contents == nil)
    #expect(pane.metalLayer.isHidden)
    #expect(clock.sleeping == 0)
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    clock.advance(by: HomeLive.beat)
    await settle()
    #expect(pane.still.layer.contents == nil)
    pane.hide(false)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("back from the background while the visit reconnects the Mac's icon stays until the picture is live again")
  func noStillOfPausedPictureAfterHiding() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.still.want(HomeLive(cardInSight: true, sceneActive: true, picture: .paused).still)
    #expect(pane.still.layer.contents != nil)
    pane.hide(true)
    pane.hide(false)
    await settle()
    #expect(pane.still.layer.contents == nil)
    #expect(clock.sleeping == 0)
    pane.still.want(HomeLive(cardInSight: true, sceneActive: true, picture: .live).still)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("a still being made as the scene hides never lands")
  func madeAcrossHideDropped() async throws {
    let (pane, making) = try await paneMaking()
    pane.hide(true)
    await making.value
    #expect(pane.still.layer.contents == nil)
  }

  @Test("a still being made as the visit ends never lands")
  func madeAcrossEndDropped() async throws {
    let (pane, making) = try await paneMaking()
    pane.end()
    await making.value
    #expect(pane.still.layer.contents == nil)
  }

  @Test("a still being made as another display is chosen never lands")
  func madeAcrossDisplayDropped() async throws {
    let (pane, making) = try await paneMaking()
    pane.show(display: Self.display(2))
    await making.value
    #expect(pane.still.layer.contents == nil)
  }

  @Test("the still goes as another display shows")
  func goesWithDisplay() async throws {
    let pane = try await paneShowing(ManualClock())
    pane.show(display: Self.display(1))
    #expect(pane.still.layer.contents != nil)
    pane.show(display: Self.display(2))
    #expect(pane.still.layer.contents == nil)
    #expect(pane.drawn.last().image == nil)
  }

  @Test("a new size of the display shown makes a still again of the generation the Mac goes on with")
  func newSizeKeepsGeneration() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    let scaled = DisplayInfo(id: 1, name: "", pixelWidth: 2016, pixelHeight: 1260, pointWidth: 1008, pointHeight: 630)
    pane.show(display: scaled)
    #expect(pane.still.layer.contents == nil)
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 2, qp: 22))
    // The still's beat alone: the first picture of the new size took the wait for it away.
    await eventually { clock.sleeping == 1 }
    clock.advance(by: HomeLive.beat)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("a picture of the display before, drawn late, makes no still, and the new display's first one does")
  func lateFrameOfDisplayBeforeSkipped() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.show(display: Self.display(2))
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    // The still's beat, and the wait for the Mac to start the display.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 2 }
    #expect(pane.still.layer.contents == nil)
    await pane.started(StreamStarted(generation: 2, display: 2, width: 2880, height: 1800))
    clock.advance(by: HomeLive.beat)
    // The still's beat, and the new generation's wait for its first picture.
    await eventually { clock.sleeping == 2 }
    #expect(pane.still.layer.contents == nil)
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 2, frame: 1, qp: 22))
    clock.advance(by: HomeLive.beat)
    await eventually { pane.still.layer.contents != nil }
  }

  @Test("a generation of the display before that starts after another is chosen makes no still")
  func generationOfDisplayBeforeSkipped() async throws {
    let clock = ManualClock()
    let pane = try await paneShowing(clock)
    pane.show(display: Self.display(2))
    await pane.started(StreamStarted(generation: 2, display: 1, width: 2880, height: 1800))
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 2, frame: 1, qp: 22))
    // The still's beat, and the wait for the Mac to start the display.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: HomeLive.beat)
    await eventually { clock.sleeping == 2 }
    #expect(pane.still.layer.contents == nil)
  }

  // A pane in a visit that shows the first display, a picture drawn, whose still is wanted and made.
  private func paneShowing(_ clock: ManualClock) async throws -> StagePane {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: Self.display(1))
    await pane.started(StreamStarted(generation: 1, display: 1, width: 2880, height: 1800))
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    pane.still.fit(tile)
    pane.still.want(.fresh(every: HomeLive.beat))
    await eventually { pane.still.layer.contents != nil }
    return pane
  }

  // A pane in a visit that shows the first display, whose first still is being made off the main actor, and what
  // makes it: the test holds the main actor, so the still can't land before the test's next step.
  private func paneMaking() async throws -> (StagePane, Task<Void, Never>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.show(display: Self.display(1))
    await pane.started(StreamStarted(generation: 1, display: 1, width: 2880, height: 1800))
    pane.drawn.drew(try StandInPicture.macBook(), PictureTag(generation: 1, frame: 1, qp: 22))
    pane.still.fit(tile)
    pane.still.want(.fresh(every: HomeLive.beat))
    let making = try #require(pane.still.making)
    await Task.yield()
    return (pane, making)
  }

  private static func display(_ id: UInt32) -> DisplayInfo {
    DisplayInfo(id: id, name: "", pixelWidth: 2880, pixelHeight: 1800, pointWidth: 1440, pointHeight: 900)
  }
}
