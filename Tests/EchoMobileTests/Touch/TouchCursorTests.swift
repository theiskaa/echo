import CoreGraphics
import Testing

@testable import EchoMobile

struct TouchCursorTests {
  private let fit = CGSize(width: 1000, height: 600)
  private let slow: CGFloat = 100

  @Test("it starts in the display's middle")
  func startsInTheMiddle() {
    let cursor = TouchCursor()
    #expect(cursor.point(in: fit) == CGPoint(x: 500, y: 300))
  }

  @Test("a slow finger moves it exactly as far as the finger moved")
  func slowFinger() {
    var cursor = TouchCursor()
    #expect(cursor.move(by: CGPoint(x: 40, y: -30), speed: slow, in: fit) == CGPoint(x: 540, y: 270))
  }

  @Test("a fast finger moves it farther, at most three times as far")
  func fastFinger() {
    var cursor = TouchCursor()
    #expect(cursor.move(by: CGPoint(x: 10, y: 0), speed: 5_000, in: fit) == CGPoint(x: 530, y: 300))
  }

  @Test("it stops at the display's edges, and pushing on holds it there")
  func edges() {
    var cursor = TouchCursor()
    #expect(cursor.move(by: CGPoint(x: 0, y: 400), speed: slow, in: fit) == CGPoint(x: 500, y: 600))
    #expect(cursor.move(by: CGPoint(x: -900, y: 50), speed: slow, in: fit) == CGPoint(x: 0, y: 600))
    #expect(cursor.place == CGPoint(x: 0, y: 1))
  }

  @Test("the same finger travel moves it the same distance on the glass at Fit and at 100%")
  func sameOnGlass() {
    let actual = CGSize(width: 1728, height: 1117)
    var atFit = TouchCursor()
    var atActual = TouchCursor()
    let before = (fit: atFit.point(in: fit), actual: atActual.point(in: actual))
    let afterFit = atFit.move(by: CGPoint(x: 50, y: 20), speed: slow, in: fit)
    let afterActual = atActual.move(by: CGPoint(x: 50, y: 20), speed: slow, in: actual)
    #expect(abs(afterFit.x - before.fit.x - 50) < 0.001)
    #expect(abs(afterActual.x - before.actual.x - 50) < 0.001)
    #expect(abs(afterActual.y - before.actual.y - 20) < 0.001)
  }

  @Test("it can be put where a touch left the Mac's pointer, and stays there as the picture's scale changes")
  func put() {
    var cursor = TouchCursor()
    cursor.put(at: CGPoint(x: 250, y: 150), in: fit)
    #expect(cursor.point(in: CGSize(width: 2000, height: 1200)) == CGPoint(x: 500, y: 300))
  }

  @Test("a touch within half a second of a tap's lift drags; one later, or a second after it, only moves")
  func armedDrag() {
    var cursor = TouchCursor()
    let untapped = cursor.lands(at: .seconds(1))
    cursor.tapped(at: .seconds(2))
    let soon = cursor.lands(at: .seconds(2) + .milliseconds(450))
    let again = cursor.lands(at: .seconds(2) + .milliseconds(500))
    cursor.tapped(at: .seconds(3))
    let late = cursor.lands(at: .seconds(3) + .milliseconds(501))
    #expect([untapped, soon, again, late] == [false, true, false, false])
  }
}
