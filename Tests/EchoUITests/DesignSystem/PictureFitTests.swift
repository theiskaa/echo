import CoreGraphics
import Testing

@testable import EchoUI

struct PictureFitTests {
  @Test("the picture takes the display's shape, as large as fits")
  func shape() {
    let wide = PictureFit.frame(display: CGSize(width: 3024, height: 1964), in: CGSize(width: 1084, height: 664))
    #expect(wide.height == 664)
    #expect(abs(wide.width / wide.height - 3024.0 / 1964.0) < 0.01)
    let tall = PictureFit.frame(display: CGSize(width: 1000, height: 1000), in: CGSize(width: 1084, height: 664))
    #expect(tall.size == CGSize(width: 664, height: 664))
  }

  @Test("a picture smaller than its room is centred")
  func centred() {
    let frame = PictureFit.frame(display: CGSize(width: 1000, height: 1000), in: CGSize(width: 1084, height: 664))
    #expect(frame.origin == CGPoint(x: 210, y: 0))
  }

  @Test("a picture asked to stand at the top keeps its place as the room under it shortens, while it still fits")
  func top() {
    let display = CGSize(width: 3024, height: 1964)
    let tall = PictureFit.frame(display: display, in: CGSize(width: 390, height: 700), top: true)
    let shorter = PictureFit.frame(display: display, in: CGSize(width: 390, height: 400), top: true)
    #expect(tall.origin == .zero)
    #expect(shorter == tall)
  }
}
