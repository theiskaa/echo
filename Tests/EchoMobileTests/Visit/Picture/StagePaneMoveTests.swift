import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneMoveTests {
  private let display = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  // The whole display's pixels at 100% on a 3x phone.
  private let pixels = CGSize(width: 4536, height: 2946)
  // What an upright phone shows of it at 100%.
  private let size = CGSize(width: 0.266, height: 0.713)

  @Test("a long move over the whole picture tells the Mac nothing as it goes, and once, for where it rests")
  func coveredMoveAsksAtRest() async throws {
    let (pane, told) = await zoomed(whole: true)
    let before = told.all.count
    for place in path(steps: 72) {
      pane.moves(shown(at: place), pixels: pixels, zoom: 1, heading: CGPoint(x: 1, y: 1))
    }
    #expect(told.all.count == before)
    let end = shown(at: CGPoint(x: 1, y: 1))
    pane.shows(end, pixels: pixels, zoom: 1)
    #expect(told.all.count == before + 1)
    let part = try #require(pane.ask.part)
    #expect(part.contains(end))
  }

  @Test("a move over places nothing is drawn of asks one part, and the next only once the Mac has started it")
  func uncoveredMoveAsksOneAtATime() async throws {
    let (pane, told) = await zoomed(whole: false)
    let before = told.all.count
    let far = shown(at: CGPoint(x: 0.9, y: 0.6))
    pane.moves(far, pixels: pixels, zoom: 1, heading: CGPoint(x: 1, y: 0))
    #expect(told.all.count == before + 1)
    let farther = shown(at: CGPoint(x: 0.1, y: 0.6))
    pane.moves(farther, pixels: pixels, zoom: 1, heading: CGPoint(x: -1, y: 0))
    #expect(told.all.count == before + 1)
    let asked = try #require(told.all.last)
    await pane.started(
      StreamStarted(generation: 3, display: 1, width: asked.width, height: asked.height, region: asked.region)
    )
    pane.moves(farther, pixels: pixels, zoom: 1, heading: CGPoint(x: -1, y: 0))
    #expect(told.all.count == before + 2)
  }

  @Test("the rest after a move asks for where the view rests, and nothing for the places the move passed")
  func restAsksWhereItRests() async throws {
    let (pane, told) = await zoomed(whole: true)
    let before = told.all.count
    pane.moves(shown(at: CGPoint(x: 0.9, y: 0.6)), pixels: pixels, zoom: 1, heading: CGPoint(x: 1, y: 0))
    pane.moves(shown(at: CGPoint(x: 0.1, y: 0.4)), pixels: pixels, zoom: 1, heading: CGPoint(x: -1, y: 0))
    let end = shown(at: CGPoint(x: 0.2, y: 0.4))
    pane.shows(end, pixels: pixels, zoom: 1)
    #expect(told.all.count == before + 1)
    let part = try #require(pane.ask.part)
    #expect(part.contains(end))
    #expect(!part.intersects(shown(at: CGPoint(x: 0.9, y: 0.6))))
  }

  @Test("the caret followed off the part drawn now asks at once, even over the whole picture")
  func caretOffThePartAsks() async throws {
    let (pane, told) = await zoomed(whole: true)
    let before = told.all.count
    let near = shown(at: CGPoint(x: 0.55, y: 0.5))
    let kept = CGRect(x: 0.6, y: 0.5, width: 0.001, height: 0.02)
    pane.moves(near, pixels: pixels, zoom: 1, heading: CGPoint(x: 1, y: 0), live: kept)
    #expect(told.all.count == before)
    let wrapped = shown(at: CGPoint(x: 0.85, y: 0.5))
    let away = CGRect(x: 0.9, y: 0.5, width: 0.001, height: 0.02)
    pane.moves(wrapped, pixels: pixels, zoom: 1, heading: CGPoint(x: 1, y: 0), live: away)
    #expect(told.all.count == before + 1)
  }

  @Test("another display forgets the part wanted mid-move, and the one asked while it waited")
  func displayForgetsTheMove() async throws {
    let (pane, _) = await zoomed(whole: false)
    pane.moves(shown(at: CGPoint(x: 0.9, y: 0.6)), pixels: pixels, zoom: 1, heading: CGPoint(x: 1, y: 0))
    #expect(pane.moving.waits)
    pane.show(
      display: DisplayInfo(id: 2, name: "", pixelWidth: 1920, pixelHeight: 1080, pointWidth: 1920, pointHeight: 1080)
    )
    #expect(pane.moving == MoveAsk())
  }

  // A pane at 100% about the display's middle, its part asked and started, with the last picture of the whole
  // display under it, or none, as a visit opened at a kept zoom has.
  private func zoomed(whole: Bool) async -> (StagePane, Recorder<Viewport>) {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: ManualClock())
    let told = Recorder<Viewport>()
    var events = StageEvents.none
    events.resized = { told.record($0) }
    pane.events = events
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.newSession()
    pane.room(PictureRoom(whole: CGSize(width: 402, height: 700)))
    pane.show(display: display)
    pane.resize(CGSize(width: 1158, height: 752), window: CGSize(width: 402, height: 874))
    if whole, let image = Self.image() {
      await pane.started(StreamStarted(generation: 1, display: 1, width: 1158, height: 752))
      pane.stills.stand(image, region: nil, over: pane.metalLayer)
    }
    pane.shows(shown(at: CGPoint(x: 0.5, y: 0.5)), pixels: pixels, zoom: 1)
    if let first = told.all.last {
      await pane.started(
        StreamStarted(generation: 2, display: 1, width: first.width, height: first.height, region: first.region)
      )
    }
    return (pane, told)
  }

  // What shows with its middle at `place`, kept on the display.
  private func shown(at place: CGPoint) -> CGRect {
    let x = min(max(place.x - size.width / 2, 0), 1 - size.width)
    let y = min(max(place.y - size.height / 2, 0), 1 - size.height)
    return CGRect(x: x, y: y, width: size.width, height: size.height)
  }

  // The places a move corner to corner passes, in `steps` even steps.
  private func path(steps: Int) -> [CGPoint] {
    (1...steps)
      .map { step in
        let share = CGFloat(step) / CGFloat(steps)
        return CGPoint(x: share, y: share)
      }
  }

  // A picture of one pixel.
  private static func image() -> CGImage? {
    CGContext(
      data: nil,
      width: 1,
      height: 1,
      bitsPerComponent: 8,
      bytesPerRow: 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )?
    .makeImage()
  }
}
