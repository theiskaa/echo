import CoreGraphics
import EchoWire
import Testing

@testable import EchoFront

struct PartFrameTests {
  // A part whose left edge is 11,315 65,535ths across, as a 3x phone shows it upright at Fit and then 3.85 times larger.
  private let part = Region(x: 11_315, y: 0, width: 20_000, height: 65_535)
  private let fit = CGSize(width: 1_179, height: 766)
  private let zoomed = CGSize(width: 4_536, height: 2_947)

  @Test("a part placed as a zoom moves scales to within half a pixel of where it rests, where whole pixels miss by two")
  func zoomLandsWithinHalfAPixel() throws {
    let scale = zoomed.width / fit.width
    let rests = PartFrame.pixels(part, in: zoomed, snapped: true).minX
    let moving = PartFrame.pixels(part, in: fit, snapped: false).minX * scale
    let snappedFirst = PartFrame.pixels(part, in: fit, snapped: true).minX * scale
    #expect(abs(moving - rests) <= 0.5)
    #expect(abs(snappedFirst - rests) > 1.8)
  }

  @Test("at rest each edge of a part stands on a whole pixel, and all of the display is all of the picture")
  func restsOnWholePixels() {
    let frame = PartFrame.pixels(part, in: zoomed, snapped: true)
    for edge in [frame.minX, frame.maxX, frame.minY, frame.maxY] {
      #expect(edge == edge.rounded())
    }
    #expect(PartFrame.pixels(nil, in: zoomed, snapped: true) == CGRect(origin: .zero, size: zoomed))
  }
}
