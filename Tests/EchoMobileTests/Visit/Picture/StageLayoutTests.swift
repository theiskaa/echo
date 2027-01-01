import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct StageLayoutTests {
  // Display Zoom's More Space on an iPad Air.
  private let moreSpace = 1.719077568134172
  // The 13-inch iPad's stage zoomed, in points.
  private let largeRoom = CGSize(width: 1366, height: 854)

  private func retina(
    _ room: CGSize,
    zoom: CGFloat = 1,
    points: CGSize,
    scale: CGFloat = 2
  ) -> StageLayout {
    StageLayout(
      room: room,
      zoom: zoom,
      display: CGSize(width: points.width * 2, height: points.height * 2),
      points: points,
      nativeScale: scale
    )
  }

  @Test("at Fit under More Space the picture is the panel's pixels, its size in points exactly those pixels")
  func fitIsPixelExact() {
    let layout = StageLayout(
      room: CGSize(width: 1373, height: 954),
      zoom: nil,
      display: nil,
      points: nil,
      nativeScale: moreSpace
    )
    #expect(layout.pixels == CGSize(width: 2360, height: 1640))
    #expect(layout.viewport == layout.pixels)
    #expect(abs(layout.size.width * moreSpace - 2360) < 0.000_001)
    #expect(abs(layout.size.height * moreSpace - 1640) < 0.000_001)
    #expect(layout.margin == .zero)
    #expect(layout.fits)
  }

  @Test("a picture smaller than the stage stands centred across and anywhere down what shows, on whole pixels")
  func narrowCentredAcross() {
    let layout = StageLayout(
      room: CGSize(width: 1180, height: 820),
      shown: CGSize(width: 1180, height: 772),
      zoom: 1,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 960, height: 600))
    #expect(layout.margin == CGSize(width: 110, height: 172))
    #expect(layout.offset(CGPoint(x: .zero, y: -100), room: CGSize(width: 1180, height: 772)).y == -100)
    #expect(layout.offset(CGPoint(x: .zero, y: -400), room: CGSize(width: 1180, height: 772)).y == -172)
    #expect(layout.offset(CGPoint(x: .zero, y: 40), room: CGSize(width: 1180, height: 772)).y == .zero)
    #expect(!layout.fits)
    let odd = retina(CGSize(width: 1373, height: 954), points: CGSize(width: 960, height: 600), scale: moreSpace)
    let across = odd.margin.width * moreSpace
    #expect(across.rounded() == across)
  }

  @Test("a picture that stands at the top scrolls nowhere down while shorter than the stage")
  func shorterStaysAtTop() {
    let room = CGSize(width: 386, height: 700)
    let layout = StageLayout(
      room: room,
      zoom: 0.5,
      display: CGSize(width: 2880, height: 1800),
      points: CGSize(width: 1440, height: 900),
      nativeScale: 3,
      atTop: true
    )
    #expect(layout.size.height < room.height)
    #expect(layout.offset(CGPoint(x: .zero, y: -100), room: room).y == .zero)
  }

  @Test("a Mac at 1x at 100% shows at its own size in points, drawn from all of its pixels")
  func lowResolutionMacZooms() {
    let layout = StageLayout(
      room: largeRoom,
      zoom: 1,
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
    let layout = retina(largeRoom, points: CGSize(width: 1512, height: 982))
    #expect(layout.size == CGSize(width: 1512, height: 982))
    #expect(layout.pixels == CGSize(width: 3024, height: 1964))
    #expect(layout.viewport == layout.pixels)
    #expect(layout.margin == .zero)
  }

  @Test("at a zoom the picture is the display's points times the zoom")
  func anyZoom() {
    let layout = retina(largeRoom, zoom: 1.5, points: CGSize(width: 1024, height: 665))
    #expect(layout.size == CGSize(width: 1536, height: 997.5))
    #expect(layout.pixels == CGSize(width: 3072, height: 1995))
    #expect(layout.viewport == CGSize(width: 2048, height: 1330))
  }

  @Test("on an iPhone's stage a Retina Mac at 100% is at its own size in points, asking for no more than its pixels")
  func phoneStage() {
    let layout = retina(CGSize(width: 874, height: 360), points: CGSize(width: 1512, height: 982), scale: 3)
    #expect(layout.size == CGSize(width: 1512, height: 982))
    #expect(layout.pixels == CGSize(width: 4536, height: 2946))
    #expect(layout.viewport == CGSize(width: 3024, height: 1964))
    #expect(layout.margin == .zero)
  }

  @Test("a zoom before the display is known fits the stage, and a screen with no scale yet lays out nothing")
  func unknowns() {
    let room = CGSize(width: 1180, height: 820)
    #expect(StageLayout(room: room, zoom: 1, display: nil, points: nil, nativeScale: 2).fits)
    let none = StageLayout(room: room, zoom: nil, display: nil, points: nil, nativeScale: .zero)
    #expect(none.pixels == .zero)
    #expect(none.size == .zero)
  }

  @Test("an offset past the zoomed picture's edge is held at it, and a picture smaller than the stage keeps its margin")
  func offsetHeldInside() {
    let room = CGSize(width: 1180, height: 820)
    let large = retina(room, points: CGSize(width: 1728, height: 1117))
    #expect(large.offset(CGPoint(x: -50, y: -50), room: room) == .zero)
    #expect(large.offset(CGPoint(x: 5_000, y: 5_000), room: room) == CGPoint(x: 548, y: 297))
    #expect(large.offset(CGPoint(x: 100, y: 100), room: room) == CGPoint(x: 100, y: 100))
    let small = retina(room, points: CGSize(width: 960, height: 600))
    #expect(small.offset(CGPoint(x: 300, y: 300), room: room) == CGPoint(x: -110, y: 0))
  }

  @Test("the layer stands over its generation's part of the display, on whole pixels, and over all of it for none")
  func layerOverItsPart() throws {
    let layout = retina(CGSize(width: 402, height: 600), points: CGSize(width: 1512, height: 982), scale: 3)
    let part = try #require(Region(x: 32_768, y: 0, width: 16_384, height: 32_768))
    let layer = layout.layer(for: part)
    #expect(layer.pixels == CGSize(width: 1134, height: 1473))
    #expect(layer.frame == CGRect(x: 756, y: 0, width: 378, height: 491))
    #expect(layout.layer(for: nil).frame == CGRect(origin: .zero, size: layout.size))
  }
}
