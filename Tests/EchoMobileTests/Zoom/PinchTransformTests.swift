import CoreGraphics
import Testing

@testable import EchoMobile

struct PinchTransformTests {
  private let size = CGSize(width: 400, height: 250)

  @Test("at its own size, scrolled where it stands, the picture is not moved")
  func standsStill() {
    let scrolled = CGPoint(x: 30, y: 12)
    let transform = PinchTransform.transform(scale: 1, offset: scrolled, scrolled: scrolled, size: size)
    #expect(transform == .identity)
  }

  @Test("the picture's corner shows where the scroll view's zoom and scroll would show it")
  func cornerAsScrollWould() {
    let scrolled = CGPoint(x: 30, y: 12)
    for scale in [0.4, 1, 1.7, 3] as [CGFloat] {
      let offset = CGPoint(x: 120 * scale, y: -40)
      let transform = PinchTransform.transform(scale: scale, offset: offset, scrolled: scrolled, size: size)
      let middle = CGPoint(x: size.width / 2, y: size.height / 2)
      // A transform of what a view holds turns about the view's middle.
      let corner = CGPoint(x: middle.x - scale * middle.x + transform.tx, y: middle.y - scale * middle.y + transform.ty)
      #expect(abs(corner.x - scrolled.x - (-offset.x)) < 0.000_001)
      #expect(abs(corner.y - scrolled.y - (-offset.y)) < 0.000_001)
    }
  }

  @Test("the scroll view takes over at the scroll the transform showed")
  func takesOver() {
    let scrolled = CGPoint(x: -18, y: 64)
    for scale in [0.5, 1.25, 2.5] as [CGFloat] {
      let offset = CGPoint(x: 77 * scale, y: 31 * scale)
      let transform = PinchTransform.transform(scale: scale, offset: offset, scrolled: scrolled, size: size)
      let back = PinchTransform.offset(of: transform, scrolled: scrolled, size: size)
      #expect(abs(back.x - offset.x) < 0.000_001)
      #expect(abs(back.y - offset.y) < 0.000_001)
    }
  }

  @Test("a point over a zoomed picture, past the view's edge, is the laid-out picture's point the zoom shows there")
  func pointUnder() {
    let size = CGSize(width: 100, height: 50)
    let transform = PinchTransform.transform(scale: 2, offset: .zero, scrolled: .zero, size: size)
    let under = PinchTransform.point(under: CGPoint(x: 150, y: 80), of: transform, size: size)
    #expect(abs(under.x - 75) < 0.001)
    #expect(abs(under.y - 40) < 0.001)
  }

  @Test("the whole picture is where the transform shows it, so the way out of full screen starts from a pinch's size")
  func frameShown() {
    let size = CGSize(width: 100, height: 50)
    let offset = CGPoint(x: 10, y: -20)
    let transform = PinchTransform.transform(scale: 0.8, offset: offset, scrolled: .zero, size: size)
    let frame = PinchTransform.frame(under: transform, size: size)
    #expect(abs(frame.minX + offset.x) < 0.001 && abs(frame.minY + offset.y) < 0.001)
    #expect(abs(frame.width - 80) < 0.001 && abs(frame.height - 40) < 0.001)
  }
}
