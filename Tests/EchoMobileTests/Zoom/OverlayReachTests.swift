import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct OverlayReachTests {
  @Test("a control smaller than a finger's target is reached in one as large, about its middle")
  func growsSmall() {
    let hint = CGRect(x: 100, y: 8, width: 60, height: 28)
    let reach = OverlayReach.frame(hint)
    #expect(reach.height == ZoomHintLook.reach)
    #expect(reach.width == 60)
    #expect(reach.midY == hint.midY)
    let map = CGRect(x: 300, y: 8, width: 30, height: 54)
    #expect(OverlayReach.frame(map).width == ZoomHintLook.reach)
    #expect(OverlayReach.frame(map).height == 54)
  }

  @Test("a control as large as a finger's target is reached in its own frame")
  func keepsLarge() {
    let map = CGRect(x: 300, y: 8, width: 84, height: 54)
    #expect(OverlayReach.frame(map) == map)
  }
}
