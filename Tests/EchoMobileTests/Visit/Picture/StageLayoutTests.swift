import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct StageLayoutTests {
  // Display Zoom's More Space on an iPad Air.
  private let moreSpace = 1.719077568134172
  // The 13-inch iPad's stage zoomed, in points.
  private let largeRoom = CGSize(width: 1366, height: 854)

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

  @Test("a picture narrower than the stage stands at its top, centred across on whole pixels")
  func narrowCentredAcross() {
    let layout = StageLayout(
      room: CGSize(width: 1180, height: 820),
      zoom: 1,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 960, height: 600))
    #expect(layout.margin == CGSize(width: 110, height: 0))
    #expect(!layout.fits)
    let odd = StageLayout(
      room: CGSize(width: 1373, height: 954),
      zoom: 1,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: moreSpace
    )
    let across = odd.margin.width * moreSpace
    #expect(across.rounded() == across)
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
    let layout = StageLayout(
      room: largeRoom,
      zoom: 1,
      display: CGSize(width: 3024, height: 1964),
      points: CGSize(width: 1512, height: 982),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 1512, height: 982))
    #expect(layout.pixels == CGSize(width: 3024, height: 1964))
    #expect(layout.viewport == layout.pixels)
    #expect(layout.margin == .zero)
  }

  @Test("at a zoom the picture is the display's points times the zoom")
  func anyZoom() {
    let layout = StageLayout(
      room: largeRoom,
      zoom: 1.5,
      display: CGSize(width: 2048, height: 1330),
      points: CGSize(width: 1024, height: 665),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 1536, height: 997.5))
    #expect(layout.pixels == CGSize(width: 3072, height: 1995))
    #expect(layout.viewport == CGSize(width: 2048, height: 1330))
  }

  @Test("on an iPhone's stage a Retina Mac at 100% is at its own size in points, asking for no more than its pixels")
  func phoneStage() {
    let layout = StageLayout(
      room: CGSize(width: 874, height: 360),
      zoom: 1,
      display: CGSize(width: 3024, height: 1964),
      points: CGSize(width: 1512, height: 982),
      nativeScale: 3
    )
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
    let large = StageLayout(
      room: room,
      zoom: 1,
      display: CGSize(width: 3456, height: 2234),
      points: CGSize(width: 1728, height: 1117),
      nativeScale: 2
    )
    #expect(large.offset(CGPoint(x: -50, y: -50), room: room) == .zero)
    #expect(large.offset(CGPoint(x: 5_000, y: 5_000), room: room) == CGPoint(x: 548, y: 297))
    #expect(large.offset(CGPoint(x: 100, y: 100), room: room) == CGPoint(x: 100, y: 100))
    let small = StageLayout(
      room: room,
      zoom: 1,
      display: CGSize(width: 1920, height: 1200),
      points: CGSize(width: 960, height: 600),
      nativeScale: 2
    )
    #expect(small.offset(CGPoint(x: 300, y: 300), room: room) == CGPoint(x: -110, y: 0))
  }

  @Test("the layer stands over its generation's part of the display, on whole pixels, and over all of it for none")
  func layerOverItsPart() throws {
    let layout = StageLayout(
      room: CGSize(width: 402, height: 600),
      zoom: 1,
      display: CGSize(width: 3024, height: 1964),
      points: CGSize(width: 1512, height: 982),
      nativeScale: 3
    )
    let part = try #require(Region(x: 32_768, y: 0, width: 16_384, height: 32_768))
    let layer = layout.layer(for: part)
    #expect(layer.pixels == CGSize(width: 1134, height: 1473))
    #expect(layer.frame == CGRect(x: 756, y: 0, width: 378, height: 491))
    #expect(layout.layer(for: nil).frame == CGRect(origin: .zero, size: layout.size))
  }

  @Test("two fingers' travel on the trackpad scrolls the Mac as far zoomed as at Fit")
  func padTravelMatchesFit() throws {
    let room = CGSize(width: 1180, height: 820)
    let display = CGSize(width: 3024, height: 1964)
    let points = CGSize(width: 1512, height: 982)
    let fit = StageLayout(room: room, zoom: nil, display: display, points: points, nativeScale: 2)
    let zoomed = StageLayout(room: room, zoom: 2, display: display, points: points, nativeScale: 2)
    let stroke = CGPoint(x: 30, y: -40)
    #expect(fit.padTravel(stroke) == stroke)
    #expect(zoomed.fitted == fit.size)
    let fitScroll = ScrollMapping.onMac(fit.padTravel(stroke), picture: fit.size, display: points)
    let zoomedScroll = ScrollMapping.onMac(zoomed.padTravel(stroke), picture: zoomed.size, display: points)
    let atFit = try #require(fitScroll)
    let whenZoomed = try #require(zoomedScroll)
    #expect(abs(atFit.x - whenZoomed.x) < 0.000_001)
    #expect(abs(atFit.y - whenZoomed.y) < 0.000_001)
  }
}
