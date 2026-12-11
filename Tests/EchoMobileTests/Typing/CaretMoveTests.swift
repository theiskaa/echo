import CoreGraphics
import Testing

@testable import EchoMobile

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
        #expect(CaretMove.shown(keeping: caret(x, y), in: shown, picture: picture) == nil)
      }
    }
  }

  @Test("a caret past the comfort zone moves the view the least that brings it back")
  func leastMove() throws {
    let right = try #require(CaretMove.shown(keeping: caret(770, 450), in: shown, picture: picture))
    let zoneRight = shown.minX + shown.width * 5 / 6
    #expect(abs(right.x - (shown.minX + 772 - zoneRight)) < 0.001)
    #expect(right.y == shown.minY)
    let below = try #require(CaretMove.shown(keeping: caret(600, 660), in: shown, picture: picture))
    let zoneBottom = shown.minY + shown.height * 4 / 5
    #expect(abs(below.y - (shown.minY + 676 - zoneBottom)) < 0.001)
    #expect(below.x == shown.minX)
  }

  @Test("a caret out of view comes a third of the way across and to the middle down")
  func outOfView() throws {
    let far = caret(900, 750)
    let moved = try #require(CaretMove.shown(keeping: far, in: shown, picture: picture))
    #expect(abs(moved.x - (far.midX - shown.width / 3)) < 0.001)
    #expect(abs(moved.y - (far.midY - shown.height / 2)) < 0.001)
  }

  @Test("the view is kept on the display")
  func keptOnTheDisplay() throws {
    let corner = try #require(CaretMove.shown(keeping: caret(1508, 970), in: shown, picture: picture))
    #expect(corner.x == picture.width - shown.width)
    #expect(corner.y == picture.height - shown.height)
  }
}
