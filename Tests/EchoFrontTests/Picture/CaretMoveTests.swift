import CoreGraphics
import EchoModel
import Testing

@testable import EchoFront

struct CaretMoveTests {
  private let picture = CGSize(width: 1512, height: 982)
  private let shown = CGRect(x: 400, y: 300, width: 402, height: 400)

  private func caret(_ x: CGFloat, _ y: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: 2, height: 16)
  }

  @Test("a caret inside the comfort zone moves nothing")
  func insideStays() {
    for x in stride(from: 480 as CGFloat, through: 720, by: 40) {
      for y in stride(from: 410 as CGFloat, through: 560, by: 30) {
        #expect(CaretMove.shown(keeping: caret(x, y), in: shown, picture: picture, look: .sample) == nil)
      }
    }
  }

  @Test("a caret past the comfort zone moves the view the least that brings it back")
  func leastMove() throws {
    let right = try #require(CaretMove.shown(keeping: caret(770, 450), in: shown, picture: picture, look: .sample))
    let zoneRight = shown.minX + shown.width * 5 / 6
    #expect(abs(right.x - (shown.minX + 772 - zoneRight)) < 0.001)
    #expect(right.y == shown.minY)
    let below = try #require(CaretMove.shown(keeping: caret(600, 660), in: shown, picture: picture, look: .sample))
    let zoneBottom = shown.minY + shown.height * 4 / 5
    #expect(abs(below.y - (shown.minY + 676 - zoneBottom)) < 0.001)
    #expect(below.x == shown.minX)
  }

  @Test("a caret out of view comes a third of the way across and to the middle down")
  func outOfView() throws {
    let far = caret(900, 750)
    let moved = try #require(CaretMove.shown(keeping: far, in: shown, picture: picture, look: .sample))
    #expect(abs(moved.x - (far.midX - shown.width / 3)) < 0.001)
    #expect(abs(moved.y - (far.midY - shown.height / 2)) < 0.001)
  }

  @Test("the view is kept on the display")
  func keptOnTheDisplay() throws {
    let corner = try #require(CaretMove.shown(keeping: caret(1508, 970), in: shown, picture: picture, look: .sample))
    #expect(corner.x == picture.width - shown.width)
    #expect(corner.y == picture.height - shown.height)
  }

  @Test("a floating keyboard moved over a still caret moves the view the least that clears it; beside it, nothing")
  func floatingKeyboard() throws {
    let still = caret(600, 450)
    let seen = still.offsetBy(dx: -shown.minX, dy: -shown.minY)
    #expect(CaretMove.shown(keeping: still, in: shown, picture: picture, look: .sample) == nil)
    let beside = CGRect(x: 250, y: 0, width: 150, height: 120)
    #expect(CaretMove.shown(keeping: still, in: shown, picture: picture, clearOf: beside, look: .sample) == nil)
    let over = CGRect(x: 120, y: seen.minY - 20, width: 200, height: 120)
    let moved = try #require(CaretMove.shown(keeping: still, in: shown, picture: picture, clearOf: over, look: .sample))
    let after = still.offsetBy(dx: -moved.x, dy: -moved.y)
    #expect(
      !after.intersects(over.insetBy(dx: -PictureLook.sample.caretClearance, dy: -PictureLook.sample.caretClearance))
    )
    #expect(moved.x == shown.minX)
    #expect(moved.y - shown.minY == seen.maxY - (over.minY - PictureLook.sample.caretClearance))
  }

  @Test("a floating keyboard over a caret the picture's edge keeps from clearing moves nothing")
  func floatingKeyboardNoRoom() {
    let whole = CGRect(origin: .zero, size: CGSize(width: 402, height: 400))
    let small = CGSize(width: 402, height: 400)
    let over = CGRect(x: 0, y: 150, width: 402, height: 100)
    #expect(CaretMove.shown(keeping: caret(200, 190), in: whole, picture: small, clearOf: over, look: .sample) == nil)
  }
}
