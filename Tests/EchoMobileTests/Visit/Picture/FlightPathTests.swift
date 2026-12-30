import CoreGraphics
import Testing

@testable import EchoMobile

struct FlightPathTests {
  private let page = CGRect(x: 0, y: 0, width: 402, height: 874)
  // The whole display on its card, and filling the glass, most of it past the glass's sides.
  private let card = CGRect(x: 8, y: 118, width: 386, height: 241.25)
  private let filling = CGRect(x: -498, y: 0, width: 1398.4, height: 874)

  @Test("the picture on the page before and on the page after lies in one place all the way into full screen")
  func onePicture() {
    let before = FlightPath.transform(from: card, to: filling, in: page)
    let after = FlightPath.transform(from: filling, to: card, in: page)
    for way: CGFloat in [0, 0.3, 1] {
      let old = shown(card, by: before, way)
      let new = shown(filling, by: after, 1 - way)
      #expect(abs(old.minX - new.minX) < 0.01 && abs(old.minY - new.minY) < 0.01)
      #expect(abs(old.width - new.width) < 0.01)
    }
  }

  // Where a part of the page shows with the page part of the way to a transform about its middle, as a layer goes.
  private func shown(_ part: CGRect, by transform: CGAffineTransform, _ way: CGFloat) -> CGRect {
    let scale = 1 + (transform.a - 1) * way
    let middle = CGPoint(x: page.midX, y: page.midY)
    return CGRect(
      x: middle.x + (part.minX - middle.x) * scale + transform.tx * way,
      y: middle.y + (part.minY - middle.y) * scale + transform.ty * way,
      width: part.width * scale,
      height: part.height * scale
    )
  }
}
