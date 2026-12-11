import CoreGraphics
import Testing

@testable import EchoMobile

struct PointerPushTests {
  // What shows on an upright phone.
  private let shown = CGRect(x: 8, y: 116, width: 386, height: 600)

  @Test("inside the margins nothing moves")
  func inside() {
    #expect(PointerPush.push(CGPoint(x: 200, y: 400), in: shown) == .zero)
  }

  @Test("past a margin the view moves exactly as far as the pointer went past it, either way")
  func past() {
    let margin = PointerPush.margin(shown.width)
    let right = PointerPush.push(CGPoint(x: shown.maxX - margin + 5, y: 400), in: shown)
    #expect(abs(right.dx - 5) < 0.000_001)
    let top = PointerPush.push(CGPoint(x: 200, y: shown.minY + 2), in: shown)
    #expect(abs(top.dy - (2 - PointerPush.margin(shown.height))) < 0.000_001)
  }

  @Test("the margin is a sixth, between 32 and 96 points")
  func margin() {
    #expect(abs(PointerPush.margin(386) - 386 / 6) < 0.000_001)
    #expect(PointerPush.margin(120) == 32)
    #expect(PointerPush.margin(1180) == 96)
  }

  @Test("a pointer out of view brings the view to it on the next move")
  func outOfView() {
    let push = PointerPush.push(CGPoint(x: 900, y: 400), in: shown)
    #expect(push.dx > 900 - shown.maxX)
  }
}
