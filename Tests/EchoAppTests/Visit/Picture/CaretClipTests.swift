import CoreGraphics
import Testing

@testable import EchoApp

struct CaretClipTests {
  // A 14-inch MacBook Pro's display at 100% on a Retina Mac, its points one for one.
  private let picture = CGSize(width: 1512, height: 982)
  // A window showing 800 × 500 of it, at its top left: the clip view's origin is at the picture's bottom left.
  private let topLeft = CGRect(x: 0, y: 482, width: 800, height: 500)

  @Test("a caret out of view comes a third of the way across and to the middle down, kept on the picture")
  func outOfView() {
    let caret = CGRect(x: 0.9, y: 0.05, width: 0.001, height: 0.02)
    #expect(CaretClip.origin(keeping: caret, shown: topLeft, picture: picture) == CGPoint(x: 712, y: 482))
  }

  @Test("a caret in the band of what shows moves nothing")
  func inSight() {
    let caret = CGRect(x: 0.25, y: 0.25, width: 0.001, height: 0.02)
    #expect(CaretClip.origin(keeping: caret, shown: topLeft, picture: picture) == nil)
  }

  @Test("a caret typed along its line just past the band's foot moves the view down the least that brings it back")
  func pastTheFoot() {
    // The band ends 400 points down what shows; the caret's foot is at 0.43 × 982 = 422.26.
    let caret = CGRect(x: 0.25, y: 0.41, width: 0.001, height: 0.02)
    let last = caret.offsetBy(dx: -0.005, dy: .zero)
    let moved = CaretClip.origin(keeping: caret, after: last, shown: topLeft, picture: picture)
    #expect(moved?.x == 0)
    #expect(abs((moved?.y ?? 0) - (482 - 22.26)) < 0.001)
  }

  @Test("along a way the window shows the whole picture, as a narrow display, the clip view keeps it where it is")
  func narrowDisplay() {
    let narrow = CGSize(width: 600, height: 982)
    // The clip view centres the narrow picture, its origin left of it, and shows its foot.
    let shown = CGRect(x: -100, y: 0, width: 800, height: 500)
    let foot = CGRect(x: 0.5, y: 0.95, width: 0.001, height: 0.02)
    #expect(CaretClip.origin(keeping: foot, shown: shown, picture: narrow) == nil)
    let head = CGRect(x: 0.5, y: 0.02, width: 0.001, height: 0.02)
    let top = CaretClip.origin(keeping: head, shown: shown, picture: narrow)
    #expect(top?.x == -100)
    #expect(top?.y == 482)
  }

  @Test("a zoom to type stands its place in the middle of what shows, kept on the picture")
  func about() {
    let size = topLeft.size
    let middle = CaretClip.origin(about: CGPoint(x: 0.5, y: 0.5), shown: size, picture: picture)
    #expect(middle == CGPoint(x: 356, y: 241))
    let corner = CaretClip.origin(about: CGPoint(x: 0.95, y: 0.02), shown: size, picture: picture)
    #expect(corner == CGPoint(x: 712, y: 482))
  }
}
