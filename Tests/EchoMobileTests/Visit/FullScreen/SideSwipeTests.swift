import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct SideSwipeTests {
  private let width: CGFloat = 400
  private let waiting = FullScreenSwipes(leading: .slides(isOut: false), trailing: .slides(isOut: false))
  private let standing = FullScreenSwipes(leading: .slides(isOut: true), trailing: .slides(isOut: true))

  @Test("a finger in from the glass's edge brings that side, and one from further in, along it or outward is the Mac's")
  func inward() {
    #expect(side(from: 10, moved: CGPoint(x: 12, y: 3), waiting) == .leading)
    #expect(side(from: 390, moved: CGPoint(x: -12, y: 3), waiting) == .trailing)
    #expect(side(from: 60, moved: CGPoint(x: 12, y: 3), waiting) == nil)
    #expect(side(from: 10, moved: CGPoint(x: 3, y: 12), waiting) == nil)
    #expect(side(from: 390, moved: CGPoint(x: 12, y: 3), waiting) == nil)
  }

  @Test("a side that stands goes back out from beside it, and a finger inward there is the Mac's")
  func outward() {
    #expect(side(from: 90, moved: CGPoint(x: -12, y: 0), standing) == .leading)
    #expect(side(from: 310, moved: CGPoint(x: 12, y: 0), standing) == .trailing)
    #expect(side(from: 90, moved: CGPoint(x: 12, y: 0), standing) == nil)
    #expect(side(from: 200, moved: CGPoint(x: -12, y: 0), standing) == nil)
  }

  @Test("a side that brings nothing leaves its edge to the Mac")
  func nothing() {
    let swipes = FullScreenSwipes(leading: nil, trailing: .acts)
    #expect(side(from: 5, moved: CGPoint(x: 12, y: 0), swipes) == nil)
    #expect(!SideSwipe.mayBegin(at: 5, width: width, swipes: swipes))
    #expect(side(from: 395, moved: CGPoint(x: -12, y: 0), swipes) == .trailing)
    #expect(SideSwipe.mayBegin(at: 395, width: width, swipes: swipes))
  }

  @Test("a side goes on the way a flick throws it, and without one stays where most of its way is behind it")
  func lands() {
    #expect(SideSwipe.stands(inward: 5, speed: 300, isOut: false, travel: 80))
    #expect(!SideSwipe.stands(inward: 70, speed: -300, isOut: false, travel: 80))
    #expect(SideSwipe.stands(inward: 40, speed: 0, isOut: false, travel: 80))
    #expect(!SideSwipe.stands(inward: 20, speed: 0, isOut: false, travel: 80))
    #expect(SideSwipe.stands(inward: -20, speed: 0, isOut: true, travel: 80))
    #expect(!SideSwipe.stands(inward: -40, speed: 0, isOut: true, travel: 80))
  }

  private func side(from landing: CGFloat, moved: CGPoint, _ swipes: FullScreenSwipes) -> StageStand.Side? {
    SideSwipe.side(from: landing, moved: moved, width: width, swipes: swipes) { _ in 70 }
  }
}
