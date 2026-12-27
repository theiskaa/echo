import CoreGraphics
import Testing

@testable import EchoMobile

struct TouchHoldTests {
  private let rest = CGPoint(x: 100, y: 200)
  private let slack: CGFloat = 10

  @Test("a finger held still then lifted right-clicks where it rested, and nothing goes down before")
  func stillLiftRightClicks() {
    var hold = TouchHold()
    hold.held(at: rest)
    #expect(hold.moved(to: CGPoint(x: 104, y: 203), slack: slack).isEmpty)
    #expect(hold.lifted() == [.rightClick(rest)])
    #expect(hold.state == .idle)
  }

  @Test("a held finger that moves past the slack grabs where it rested, drags with it, and drops as it lifts")
  func moveDrags() {
    var hold = TouchHold()
    hold.held(at: rest)
    let away = CGPoint(x: 130, y: 200)
    #expect(hold.moved(to: away, slack: slack) == [.grab(rest), .drag(away)])
    let farther = CGPoint(x: 160, y: 220)
    #expect(hold.moved(to: farther, slack: slack) == [.drag(farther)])
    #expect(hold.moved(to: rest, slack: slack) == [.drag(rest)])
    #expect(hold.lifted() == [.drop(byHand: true)])
  }

  @Test("another finger or a cut right-clicks nothing: a still hold's mark goes, and a drag under way drops")
  func endedRightClicksNothing() {
    var still = TouchHold()
    still.held(at: rest)
    #expect(still.ended() == [.letGo])
    #expect(still.lifted().isEmpty)
    var dragging = TouchHold()
    dragging.held(at: rest)
    _ = dragging.moved(to: CGPoint(x: 200, y: 200), slack: slack)
    #expect(dragging.ended() == [.drop(byHand: false)])
    #expect(dragging.lifted().isEmpty)
  }

  @Test("with no hold, a move or a lift sends nothing")
  func idle() {
    var hold = TouchHold()
    #expect(hold.moved(to: rest, slack: slack).isEmpty)
    #expect(hold.lifted().isEmpty)
  }
}
