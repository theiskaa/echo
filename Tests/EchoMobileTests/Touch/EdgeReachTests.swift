import CoreGraphics
import Testing

@testable import EchoMobile

struct EdgeReachTests {
  // An iPad Air's window in landscape, the picture at Fit under the bar and above the keys row, whose top is at 916.
  private let picture = CGRect(x: 8, y: 60, width: 1357, height: 848)
  private let aboveRow = CGRect(x: 0, y: 0, width: 1373, height: 916)
  private let down = CGPoint(x: 0, y: 5)
  private let up = CGPoint(x: 0, y: -5)

  @Test("a swipe that lands within a band and moves in sends the pointer to that edge, at the finger's place along it")
  func band() {
    let edges = EdgeReach(picture: picture, shown: aboveRow)
    #expect(edges.reach(from: CGPoint(x: 400, y: 70), moving: down) == CGPoint(x: 392, y: 0))
    #expect(edges.reach(from: CGPoint(x: 1360, y: 300), moving: CGPoint(x: -4, y: 1)) == CGPoint(x: 1357, y: 240))
  }

  @Test("one that lands further in, or moves along or out of its band, belongs to the picture")
  func furtherIn() {
    let edges = EdgeReach(picture: picture, shown: aboveRow)
    #expect(edges.reach(from: CGPoint(x: 400, y: 200), moving: down) == nil)
    #expect(edges.reach(from: CGPoint(x: 400, y: 70), moving: up) == nil)
    #expect(edges.reach(from: CGPoint(x: 400, y: 70), moving: CGPoint(x: 5, y: 0)) == nil)
  }

  @Test("a corner sends the pointer to the corner")
  func corner() {
    let edges = EdgeReach(picture: picture, shown: aboveRow)
    #expect(edges.reach(from: CGPoint(x: 12, y: 64), moving: CGPoint(x: 3, y: 0)) == .zero)
  }

  @Test("above the keys row the bottom band runs along the picture's own bottom edge, where a swipe up reaches it")
  func bottomEdgeAtFit() {
    let edges = EdgeReach(picture: picture, shown: aboveRow)
    #expect(edges.reach(from: CGPoint(x: 700, y: 900), moving: up) == CGPoint(x: 692, y: 848))
    #expect(edges.reach(from: CGPoint(x: 700, y: 880), moving: up) == nil)
    #expect(edges.reach(from: CGPoint(x: 700, y: 912), moving: up) == nil)
  }

  @Test("with the keyboard up the bottom band sits above it")
  func keyboardUp() {
    let edges = EdgeReach(picture: picture, shown: CGRect(x: 0, y: 0, width: 1373, height: 500))
    #expect(edges.reach(from: CGPoint(x: 700, y: 490), moving: up) == CGPoint(x: 692, y: 848))
    #expect(edges.reach(from: CGPoint(x: 700, y: 850), moving: up) == nil)
  }

  @Test("at 100% the bands are the edges of the part shown, and the pointer goes to the display's own edge")
  func actualSize() {
    let large = CGRect(x: -500, y: -300, width: 3456, height: 2234)
    let edges = EdgeReach(picture: large, shown: CGRect(x: 0, y: 0, width: 1373, height: 954))
    #expect(edges.reach(from: CGPoint(x: 5, y: 400), moving: CGPoint(x: 6, y: 0)) == CGPoint(x: 0, y: 700))
  }

  @Test("two fingers whose landings' middle is within 44 points of the right edge are Notification Center's")
  func notificationCenter() {
    let edges = EdgeReach(picture: picture, shown: aboveRow)
    #expect(edges.isNotificationCenter(CGPoint(x: 1330, y: 400)))
    #expect(!edges.isNotificationCenter(CGPoint(x: 1300, y: 400)))
    #expect(!edges.isNotificationCenter(CGPoint(x: 1330, y: 912)))
  }

  @Test("zoomed, a band and Notification Center's reach act only where the picture's own edge is in them")
  func zoomedEdges() {
    let shown = CGRect(x: 0, y: 0, width: 400, height: 600)
    let middle = EdgeReach(picture: CGRect(x: -500, y: -300, width: 1500, height: 1000), shown: shown, zoomed: true)
    #expect(middle.reach(from: CGPoint(x: 5, y: 300), moving: CGPoint(x: 20, y: 0)) == nil)
    #expect(!middle.isNotificationCenter(CGPoint(x: 390, y: 300)))
    let atLeft = EdgeReach(picture: CGRect(x: 0, y: -300, width: 1500, height: 1000), shown: shown, zoomed: true)
    #expect(atLeft.reach(from: CGPoint(x: 5, y: 300), moving: CGPoint(x: 20, y: 0))?.x == 0)
  }
}
