import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct StageLayoutTests {
  // Display Zoom's More Space on an iPad Air.
  private let moreSpace = 1.719077568134172

  @Test("at Fit under More Space the picture is the panel's pixels, its size in points exactly those pixels")
  func fitIsPixelExact() {
    let layout = StageLayout(room: CGSize(width: 1373, height: 954), scale: .fit, display: nil, nativeScale: moreSpace)
    #expect(layout.pixels == CGSize(width: 2360, height: 1640))
    #expect(abs(layout.size.width * moreSpace - 2360) < 0.000_001)
    #expect(abs(layout.size.height * moreSpace - 1640) < 0.000_001)
    #expect(layout.margin == .zero)
    #expect(layout.roundsPicture)
  }

  @Test("at 100% the picture is the display's pixels, centred on whole pixels while smaller than the stage")
  func actualCentred() {
    let layout = StageLayout(
      room: CGSize(width: 1180, height: 820),
      scale: .actual,
      display: CGSize(width: 1920, height: 1200),
      nativeScale: 2
    )
    #expect(layout.pixels == CGSize(width: 1920, height: 1200))
    #expect(layout.size == CGSize(width: 960, height: 600))
    #expect(layout.margin == CGSize(width: 110, height: 110))
    #expect(!layout.roundsPicture)
    let odd = StageLayout(
      room: CGSize(width: 1373, height: 954),
      scale: .actual,
      display: CGSize(width: 1920, height: 1200),
      nativeScale: moreSpace
    )
    let across = odd.margin.width * moreSpace
    #expect(across.rounded() == across)
  }

  @Test("at 100% a display larger than the stage scrolls from the stage's edge, with no margin")
  func actualLarger() {
    let layout = StageLayout(
      room: CGSize(width: 1180, height: 820),
      scale: .actual,
      display: CGSize(width: 3456, height: 2234),
      nativeScale: 2
    )
    #expect(layout.size == CGSize(width: 1728, height: 1117))
    #expect(layout.margin == .zero)
  }

  @Test("100% before the display is known fits the stage, and a screen with no scale yet lays out nothing")
  func unknowns() {
    let room = CGSize(width: 1180, height: 820)
    #expect(StageLayout(room: room, scale: .actual, display: nil, nativeScale: 2).roundsPicture)
    let none = StageLayout(room: room, scale: .fit, display: nil, nativeScale: .zero)
    #expect(none.pixels == .zero)
    #expect(none.size == .zero)
  }

  @Test(
    "an offset past the picture's edge at 100% is held at it, and a picture smaller than the stage keeps its margins"
  )
  func offsetHeldInside() {
    let room = CGSize(width: 1180, height: 820)
    let large = StageLayout(room: room, scale: .actual, display: CGSize(width: 3456, height: 2234), nativeScale: 2)
    #expect(large.offset(CGPoint(x: -50, y: -50), room: room) == .zero)
    #expect(large.offset(CGPoint(x: 5_000, y: 5_000), room: room) == CGPoint(x: 548, y: 297))
    #expect(large.offset(CGPoint(x: 100, y: 100), room: room) == CGPoint(x: 100, y: 100))
    let small = StageLayout(room: room, scale: .actual, display: CGSize(width: 1920, height: 1200), nativeScale: 2)
    #expect(small.offset(CGPoint(x: 300, y: 300), room: room) == CGPoint(x: -110, y: -110))
  }
}
