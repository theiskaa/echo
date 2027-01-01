import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoMobile

/// A zoomed picture with the whole display's under it, whatever the visit began with.
@MainActor
struct StagePaneWholeTests {
  private let display = DisplayInfo.retina14
  private let fit = Viewport(display: 1, width: 1158, height: 752)
  private let window = CGSize(width: 402, height: 874)
  private let part = CGRect(x: 0.4, y: 0.1, width: 0.27, height: 0.7)
  // What each picture drawn tells the pane, delivered as it is drawn.
  private let drawn = HeldTells()

  @Test("a visit that opens zoomed shows the whole display first, then its part over that picture")
  func opensZoomed() async throws {
    let (pane, told) = pane()
    #expect(told.all == [fit])
    try await answer(pane, told, generation: 1)
    #expect(told.all.last?.region != nil)
    #expect(pane.metalLayer.opacity == 1)
    await start(pane, told, generation: 2)
    #expect(pane.stills.cover.whole != nil)
    #expect(pane.stills.cover.showsWhole)
  }

  @Test("carried on zoomed, the sharp part stays in sight while the whole display comes to lie under the new one")
  func carriesOnZoomed() async throws {
    let (pane, told) = try await zoomed()
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    VisitSurface.stage(pane).sessionPictures?()
    pane.newSession()
    pane.show(display: display)
    pane.stage.spans = { region in 4536 * CGFloat(region.map { Pointer.share($0.width) } ?? 1) }
    #expect(told.all.last == fit)
    try await answer(pane, told, generation: 1, qp: 44)
    #expect(told.all.last?.region != nil)
    #expect(pane.metalLayer.opacity == 0)
    #expect(pane.stills.cover.before != nil)
    await start(pane, told, generation: 2)
    #expect(pane.stills.cover.before != nil)
    #expect(!pane.stills.cover.carried)
    #expect(pane.stills.cover.whole?.width == Int(fit.width))
  }

  @Test("once the Mac was locked nothing drawn before lies under the picture, and the whole display is asked afresh")
  func lockDropsWhatLay() async throws {
    let (pane, told) = try await zoomed()
    #expect(pane.stills.cover.whole != nil)
    pane.draw(.studio(.controlling))
    pane.draw(.studio(.controlling, pictureShown: false) { .connected($0) })
    #expect(pane.stills.cover.whole == nil)
    #expect(told.all.last?.region != nil)
    pane.draw(.studio(.controlling))
    #expect(told.all.last == fit)
    try await answer(pane, told, generation: 3)
    #expect(told.all.last?.region != nil)
  }

  @Test("a Mac locked as the visit begins is asked for the part only once its screen shows, over none of the lock's")
  func beginsLocked() async throws {
    let (pane, told) = pane()
    pane.draw(.studio(.controlling, pictureShown: false) { .connected($0) })
    try await answer(pane, told, generation: 1)
    #expect(told.all.allSatisfy { $0.region == nil })
    pane.draw(.studio(.controlling))
    #expect(told.all.last?.region != nil)
  }

  @Test("another display chosen while a message stands begins with its whole picture once the message goes")
  func displayChosenBehindAMessage() async throws {
    let (pane, told) = try await zoomed()
    pane.draw(.studio(.controlling))
    pane.draw(.studio(.controlling, pictureShown: false) { .connected($0) })
    pane.show(display: .screen(2, width: 1512, height: 982))
    pane.resize(CGSize(width: 4536, height: 2946), window: window, shown: part, fit: CGSize(width: 1158, height: 752))
    pane.draw(.studio(.controlling))
    #expect(told.all.last == Viewport(display: 2, width: 1158, height: 752))
  }

  @Test("the whole picture at a new size of the display lies under a zoom though the Mac went on with the same picture")
  func newSizeKeepsTheWhole() async throws {
    let (pane, told) = pane(zoomed: false)
    try await answer(pane, told, generation: 1)
    #expect(pane.wholeFirst.isDrawn)
    pane.show(display: .screen(1, width: 1280, height: 831))
    pane.resize(CGSize(width: 1158, height: 752), window: window)
    pane.drawn.drew(try #require(CGImage.pixel()), PictureTag(generation: 1, frame: 2, qp: 22))
    drawn.deliver()
    #expect(pane.wholeFirst.isDrawn)
    pane.shows(part, pixels: CGSize(width: 3840, height: 2493), zoom: 1)
    await start(pane, told, generation: 2)
    #expect(pane.stills.cover.showsWhole)
  }

  // A pane on its part, over the whole display's picture.
  private func zoomed() async throws -> (StagePane, Recorder<Viewport>) {
    let (pane, told) = pane()
    try await answer(pane, told, generation: 1)
    #expect(told.all.last?.region != nil)
    try await answer(pane, told, generation: 2)
    #expect(pane.metalLayer.opacity == 1)
    return (pane, told)
  }

  // The Mac starts what it was last asked for.
  private func start(_ pane: StagePane, _ told: Recorder<Viewport>, generation: UInt32) async {
    guard let asked = told.all.last else {
      return
    }
    await pane.started(
      StreamStarted(
        generation: generation,
        display: 1,
        width: asked.width,
        height: asked.height,
        region: asked.region
      )
    )
  }

  // The Mac starts what it was last asked for, and its first picture is drawn at that size.
  private func answer(_ pane: StagePane, _ told: Recorder<Viewport>, generation: UInt32, qp: UInt8 = 22) async throws {
    await start(pane, told, generation: generation)
    let asked = try #require(told.all.last)
    let context = CGContext(
      data: nil,
      width: Int(asked.width),
      height: Int(asked.height),
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
    )
    let image = try #require(context?.makeImage())
    pane.drawn.drew(image, PictureTag(generation: generation, frame: 1, qp: qp, isKey: true))
    drawn.deliver()
  }

  // A pane laid out for the display, at a kept zoom or at Fit, and what it tells the Mac.
  private func pane(zoomed: Bool = true) -> (StagePane, Recorder<Viewport>) {
    let pane = StagePane(
      clipboard: MobileClipboard(.empty),
      choice: { KeyboardChoice() },
      clock: ManualClock(),
      drawn: DrawnPicture(tell: drawn.hold)
    )
    let told = Recorder<Viewport>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    events.keptZoom = { _ in zoomed ? KeptZoom(zoom: 1, middle: CGPoint(x: 0.5, y: 0.5)) : nil }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    pane.room(PictureRoom(whole: CGSize(width: 402, height: 700)))
    pane.show(display: display)
    let fitted = CGSize(width: 1158, height: 752)
    pane.resize(
      zoomed ? CGSize(width: 4536, height: 2946) : fitted,
      window: window,
      shown: zoomed ? part : nil,
      fit: fitted
    )
    return (pane, told)
  }
}
