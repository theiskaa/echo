import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct SideSwipeTests {
  private let width: CGFloat = 400

  @Test("a finger in from the glass's edge brings that side, and one from further in, along it or outward is the Mac's")
  func inward() {
    #expect(side(from: 10, moved: CGPoint(x: 12, y: 3), .brings) == .leading)
    #expect(side(from: 390, moved: CGPoint(x: -12, y: 3), .brings) == .trailing)
    #expect(side(from: 60, moved: CGPoint(x: 12, y: 3), .brings) == nil)
    #expect(side(from: 10, moved: CGPoint(x: 3, y: 12), .brings) == nil)
    #expect(side(from: 390, moved: CGPoint(x: 12, y: 3), .brings) == nil)
  }

  @Test("a side that stands goes back out from beside it, as far in as it reaches, and a finger inward is the Mac's")
  func outward() {
    #expect(side(from: 90, moved: CGPoint(x: -12, y: 0), .sendsAway) == .leading)
    #expect(side(from: 350, moved: CGPoint(x: 12, y: 0), .sendsAway) == .trailing)
    #expect(side(from: 310, moved: CGPoint(x: 12, y: 0), .sendsAway) == nil)
    #expect(side(from: 90, moved: CGPoint(x: 12, y: 0), .sendsAway) == nil)
    #expect(side(from: 200, moved: CGPoint(x: -12, y: 0), .sendsAway) == nil)
  }

  @Test("where a finger brings nothing both edges are the Mac's, and else the first move at either is waited for")
  func nothing() {
    #expect(side(from: 5, moved: CGPoint(x: 12, y: 0), nil) == nil)
    for landing in [5, 395] as [CGFloat] {
      #expect(!SideSwipe.mayBegin(at: landing, width: width, swipe: nil))
      #expect(SideSwipe.mayBegin(at: landing, width: width, swipe: .brings))
    }
    #expect(!SideSwipe.mayBegin(at: 200, width: width, swipe: .brings))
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

  private func side(from landing: CGFloat, moved: CGPoint, _ swipe: FullScreenSwipe?) -> StageStand.Side? {
    SideSwipe.side(from: landing, moved: moved, width: width, swipe: swipe, reach: [.leading: 70, .trailing: 20])
  }
}
