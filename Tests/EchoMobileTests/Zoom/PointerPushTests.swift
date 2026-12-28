import CoreGraphics
import Testing

@testable import EchoMobile

struct PointerPushTests {
  // What shows on an upright phone.
  private let shown = CGRect(x: 8, y: 116, width: 386, height: 600)

  @Test("a pointer the view left behind comes back to the nearest margin's line, and one that shows stays")
  func keptInSight() throws {
    let margin = PointerPush.margin(shown.width)
    let down = PointerPush.margin(shown.height)
    #expect(PointerPush.kept(CGPoint(x: 200, y: 400), in: shown) == nil)
    let kept = try #require(PointerPush.kept(CGPoint(x: 900, y: 50), in: shown))
    #expect(abs(kept.x - (shown.maxX - margin)) < 0.001)
    #expect(abs(kept.y - (shown.minY + down)) < 0.001)
  }

  @Test("inside the margins nothing moves")
  func inside() {
    let push = PointerPush()
    #expect(push.push(CGPoint(x: 200, y: 400), in: shown) == .zero)
  }

  @Test("past a margin the view moves exactly as far as the pointer went past it, either way")
  func past() {
    let push = PointerPush()
    let margin = PointerPush.margin(shown.width)
    let right = push.push(CGPoint(x: shown.maxX - margin + 5, y: 400), in: shown)
    #expect(abs(right.dx - 5) < 0.000_001)
    let top = push.push(CGPoint(x: 200, y: shown.minY + 2), in: shown)
    #expect(abs(top.dy - (2 - PointerPush.margin(shown.height))) < 0.000_001)
  }

  @Test("the margin grows with what shows, within its bounds")
  func margin() {
    let lengths: [CGFloat] = [100, 300, 450, 2000]
    let margins = lengths.map(PointerPush.margin)
    #expect(margins == margins.sorted())
    #expect(margins[1] < margins[2])
    #expect(margins.first == margins.first.map { _ in PointerPush.margin(50) })
    #expect(margins.last == PointerPush.margin(5000))
  }

  @Test("a pointer out of view brings the view to it, inside the margin, on the next move")
  func outOfView() {
    var push = PointerPush()
    let away = CGPoint(x: 900, y: 400)
    push.stands(away, in: shown)
    #expect(abs(push.push(away, in: shown).dx - (900 - shown.maxX + PointerPush.margin(shown.width))) < 0.001)
  }

  @Test("a pointer already past the lines may stand there, and pushes only as it goes further")
  func placedPast() {
    var push = PointerPush()
    let put = CGPoint(x: shown.maxX - 10, y: shown.minY + 10)
    push.stands(put, in: shown)
    for wobble in [put, CGPoint(x: put.x - 4, y: put.y + 4), put] {
      #expect(push.push(wobble, in: shown) == .zero)
    }
    let further = push.push(CGPoint(x: put.x + 3, y: put.y - 2), in: shown)
    #expect(abs(further.dx - 3) < 0.001 && abs(further.dy + 2) < 0.001)
  }
}
