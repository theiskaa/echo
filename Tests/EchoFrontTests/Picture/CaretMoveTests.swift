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

  @Test("a caret inside the band moves nothing")
  func insideStays() {
    for x in stride(from: 490 as CGFloat, through: 710, by: 40) {
      for y in stride(from: 410 as CGFloat, through: 590, by: 30) {
        #expect(CaretMove.shown(keeping: caret(x, y), in: shown, picture: picture, look: .sample) == nil)
      }
    }
  }

  @Test("typing past four fifths across puts the caret back at three fifths, by a move that grows evenly past the edge")
  func alongComesBack() throws {
    var moves: [CGFloat] = []
    for x in [722, 760, 799, 801, 803, 900] as [CGFloat] {
      let typed = caret(x, 450)
      let last = typed.offsetBy(dx: -8, dy: .zero)
      let moved = try #require(
        CaretMove.shown(keeping: typed, after: last, in: shown, picture: picture, look: .sample)
      )
      #expect(abs(typed.maxX - moved.x - shown.width * 0.6) < 0.001)
      #expect(moved.y == shown.minY)
      moves.append(moved.x - shown.minX)
    }
    for (move, next) in zip(moves, moves.dropFirst()) {
      #expect(next > move)
    }
    #expect(abs(moves[4] - moves[3] - 2) < 0.001)
  }

  @Test("deleting back past a fifth across puts the caret back at two fifths")
  func backComesBack() throws {
    let typed = caret(470, 450)
    let last = typed.offsetBy(dx: 8, dy: .zero)
    let moved = try #require(CaretMove.shown(keeping: typed, after: last, in: shown, picture: picture, look: .sample))
    #expect(abs(typed.minX - moved.x - shown.width * 0.4) < 0.001)
  }

  @Test("a line wrapping to its start shows most of the new line: a quarter across, and down only past the band")
  func lineWraps() throws {
    let last = caret(780, 450)
    let wrapped = caret(200, 470)
    let moved = try #require(CaretMove.shown(keeping: wrapped, after: last, in: shown, picture: picture, look: .sample))
    #expect(abs(wrapped.minX - moved.x - shown.width / 4) < 0.001)
    #expect(moved.y == shown.minY)
    let below = caret(600, 640)
    let down = try #require(
      CaretMove.shown(keeping: below, after: caret(600, 620), in: shown, picture: picture, look: .sample)
    )
    #expect(abs(below.minY - down.y - shown.height / 2) < 0.001)
  }

  @Test("a caret in a new place comes a third of the way across and halfway down")
  func newPlace() throws {
    let far = caret(900, 750)
    for last in [nil, caret(500, 320)] {
      let moved = try #require(
        CaretMove.shown(keeping: far, after: last, in: shown, picture: picture, look: .sample)
      )
      #expect(abs(far.minX - moved.x - shown.width / 3) < 0.001)
      #expect(abs(far.minY - moved.y - shown.height / 2) < 0.001)
    }
  }

  @Test("a caret told again under a point and a half from the last is the last, and moves nothing at the band's edge")
  func stillIsTheSame() {
    let last = caret(719, 450)
    let near = CGRect(x: 720, y: 450.5, width: 2, height: 16.5)
    #expect(CaretMove.shown(keeping: near, after: last, in: shown, picture: picture, look: .sample) == nil)
    let moved = caret(721.5, 450)
    #expect(CaretMove.shown(keeping: moved, after: last, in: shown, picture: picture, look: .sample) != nil)
  }

  @Test("a steady line typed moves the view a handful of times each hundred characters, never back, caret in sight")
  func steadyLine() {
    let typed = TypedLine.type(look: .sample)
    // A line many times as wide as what shows moves the view, but only now and then.
    #expect(typed.moves > 0)
    #expect(typed.moves <= 10)
    #expect(typed.reversals == 0)
    #expect(typed.hidden == 0)
  }

  @Test("the view is kept on the display")
  func keptOnTheDisplay() throws {
    let corner = try #require(CaretMove.shown(keeping: caret(1508, 970), in: shown, picture: picture, look: .sample))
    #expect(corner.x == picture.width - shown.width)
    #expect(corner.y == picture.height - shown.height)
  }

  @Test("over a window that shows across, a caret at its margin moves nothing, and one under the keyboard only down it")
  func overAWindow() throws {
    let window = CGRect(x: 400, y: 200, width: 402, height: 600)
    let move = { (caret: CGRect, shown: CGRect) in
      CaretMove.shown(keeping: caret, in: shown, picture: picture, over: window, look: .sample)
    }
    #expect(move(caret(404, 450), shown) == nil)
    let down = try #require(move(caret(404, 780), shown))
    #expect(down == CGPoint(x: 400, y: 400))
    let whole = CGRect(x: 400, y: 200, width: 402, height: 600)
    #expect(move(caret(404, 795), whole) == nil)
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
