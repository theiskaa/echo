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

  @Test("a short map against the stage's top is reached in a whole target moved down inside the stage")
  func keptInside() {
    let stage = CGRect(x: 0, y: 0, width: 402, height: 700)
    let map = CGRect(x: 310, y: 8, width: 84, height: 23.6)
    let reach = OverlayReach.frame(map, in: stage)
    #expect(reach.minY == stage.minY)
    #expect(reach.height == ZoomHintLook.reach)
    #expect(reach.contains(CGPoint(x: map.midX, y: map.maxY)))
  }

  @Test("the hint's reach and the map's stay above the stats card, so a tap on either never lands on it")
  func clearOfTheStats() {
    let hint = CGRect(x: 100, y: ZoomHintLook.top, width: 60, height: ZoomHintLook.height)
    let map = CGRect(origin: CGPoint(x: 300, y: ZoomHintLook.mapInset), size: ZoomHintLook.map)
    #expect(OverlayReach.frame(hint).maxY <= ZoomHintLook.foot)
    #expect(OverlayReach.frame(map).maxY <= ZoomHintLook.foot)
    #if os(iOS)
      #expect(ViewerLayout.statsTop > ZoomHintLook.foot)
    #endif
  }
}
