import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct StageLayoutTests {
  // Display Zoom's More Space on an iPad Air.
  private let moreSpace = 1.719077568134172
  // The 13-inch iPad's stage at 100%, in points.
  private let largeRoom = CGSize(width: 1366, height: 854)

  @Test("at Fit under More Space the picture is the panel's pixels, its size in points exactly those pixels")
  func fitIsPixelExact() {
    let layout = StageLayout(
      room: CGSize(width: 1373, height: 954),
      scale: .fit,
      display: nil,
      points: nil,
      nativeScale: moreSpace
    )
    #expect(layout.pixels == CGSize(width: 2360, height: 1640))
    #expect(layout.viewport == layout.pixels)
    #expect(abs(layout.size.width * moreSpace - 2360) < 0.000_001)
    #expect(abs(layout.size.height * moreSpace - 1640) < 0.000_001)
    #expect(layout.margin == .zero)
    #expect(layout.roundsPicture)
  }

  @Test("at 100% a Mac smaller than the stage fits it, centred on whole pixels")
  func actualCentred() {
    let layout = StageLayout(
      room: CGSize(width: 1180, height: 820),
      scale: .actual,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: 2
    )
    #expect(layout.pixels == CGSize(width: 2360, height: 1476))
    #expect(layout.size == CGSize(width: 1180, height: 738))
    #expect(layout.margin == CGSize(width: 0, height: 41))
    #expect(!layout.roundsPicture)
    let odd = StageLayout(
      room: CGSize(width: 1373, height: 954),
      scale: .actual,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: moreSpace
    )
    let down = odd.margin.height * moreSpace
    #expect(down.rounded() == down)
  }

  @Test("a Mac at 1x at 100% shows at its own size in points, drawn from all of its pixels")
  func lowResolutionMacZooms() {
    let layout = StageLayout(
      room: largeRoom,
      scale: .actual,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 1920, height: 1200),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 1920, height: 1200))
    #expect(layout.pixels == CGSize(width: 3840, height: 2400))
    #expect(layout.viewport == CGSize(width: 1920, height: 1200))
    #expect(layout.margin == .zero)
  }

  @Test("a Retina Mac at 100% is one of its pixels to each pixel of a Retina iPad")
  func retinaMacPixelExact() {
    let layout = StageLayout(
      room: largeRoom,
      scale: .actual,
      display: CGSize(width: 3024, height: 1964),
      points: CGSize(width: 1512, height: 982),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 1512, height: 982))
    #expect(layout.pixels == CGSize(width: 3024, height: 1964))
    #expect(layout.viewport == layout.pixels)
    #expect(layout.margin == .zero)
  }

  @Test("a Retina mode with larger text at 100% fits the stage in its own shape rather than shrinking below Fit")
  func largerTextFits() {
    let layout = StageLayout(
      room: largeRoom,
      scale: .actual,
      display: CGSize(width: 2048, height: 1330),
      points: CGSize(width: 1024, height: 665),
      nativeScale: 2
    )
    #expect(layout.pixels == CGSize(width: 2630, height: 1708))
    #expect(layout.size == CGSize(width: 1315, height: 854))
    #expect(layout.viewport == CGSize(width: 2048, height: 1330))
    #expect(layout.margin == CGSize(width: 25.5, height: 0))
  }

  @Test("a big Mac at 100% stays one to one and scrolls from the stage's edge, with no margin")
  func bigMacUnchanged() {
    let layout = StageLayout(
      room: largeRoom,
      scale: .actual,
      display: CGSize(width: 3456, height: 2234),
      points: CGSize(width: 1728, height: 1117),
      nativeScale: 2
    )
    #expect(layout.pixels == CGSize(width: 3456, height: 2234))
    #expect(layout.size == CGSize(width: 1728, height: 1117))
    #expect(layout.viewport == layout.pixels)
    #expect(layout.margin == .zero)
  }

  @Test("on an iPhone's stage a Retina Mac at 100% is at its own size in points, asking for no more than its pixels")
  func phoneStage() {
    let layout = StageLayout(
      room: CGSize(width: 874, height: 360),
      scale: .actual,
      display: CGSize(width: 3024, height: 1964),
      points: CGSize(width: 1512, height: 982),
      nativeScale: 3
    )
    #expect(layout.size == CGSize(width: 1512, height: 982))
    #expect(layout.pixels == CGSize(width: 4536, height: 2946))
    #expect(layout.viewport == CGSize(width: 3024, height: 1964))
    #expect(layout.margin == .zero)
  }

  @Test("100% before the display is known fits the stage, and a screen with no scale yet lays out nothing")
  func unknowns() {
    let room = CGSize(width: 1180, height: 820)
    #expect(StageLayout(room: room, scale: .actual, display: nil, points: nil, nativeScale: 2).roundsPicture)
    let none = StageLayout(room: room, scale: .fit, display: nil, points: nil, nativeScale: .zero)
    #expect(none.pixels == .zero)
    #expect(none.size == .zero)
  }

  @Test(
    "an offset past the picture's edge at 100% is held at it, and a picture smaller than the stage keeps its margins"
  )
  func offsetHeldInside() {
    let room = CGSize(width: 1180, height: 820)
    let large = StageLayout(
      room: room,
      scale: .actual,
      display: CGSize(width: 3456, height: 2234),
      points: CGSize(width: 1728, height: 1117),
      nativeScale: 2
    )
    #expect(large.offset(CGPoint(x: -50, y: -50), room: room) == .zero)
    #expect(large.offset(CGPoint(x: 5_000, y: 5_000), room: room) == CGPoint(x: 548, y: 297))
    #expect(large.offset(CGPoint(x: 100, y: 100), room: room) == CGPoint(x: 100, y: 100))
    let small = StageLayout(
      room: room,
      scale: .actual,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: 2
    )
    #expect(small.offset(CGPoint(x: 300, y: 300), room: room) == CGPoint(x: 0, y: -41))
  }
}
