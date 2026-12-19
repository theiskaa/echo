import CoreGraphics
import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct SystemSwipeTests {
  // A swipe of three fingers to `travel`, its action sent as the stage would.
  private static func swipe(_ swipe: inout SystemSwipe, _ travel: CGPoint) -> SystemAction? {
    swipe.began(.three)
    let action = swipe.moved(by: travel)
    if let action {
      swipe.sent(.systemAction(SystemActionRequest(action)))
    }
    swipe.ended()
    return action
  }

  @Test("three fingers moving left past 60 points are the desktop to the right, and moving right the one to the left")
  func desktops() {
    var swipe = SystemSwipe()
    #expect(Self.swipe(&swipe, CGPoint(x: -61, y: 5)) == .desktopRight)
    #expect(Self.swipe(&swipe, CGPoint(x: 70, y: -10)) == .desktopLeft)
  }

  @Test("three fingers up are Mission Control and down the front app's windows")
  func upAndDown() {
    var first = SystemSwipe()
    var second = SystemSwipe()
    #expect(Self.swipe(&first, CGPoint(x: 0, y: -60)) == .missionControl)
    #expect(Self.swipe(&second, CGPoint(x: 0, y: 60)) == .appWindows)
  }

  @Test("a diagonal swipe takes the axis that reaches 60 points while twice the other, once it is, and sends once")
  func diagonal() {
    var swipe = SystemSwipe()
    swipe.began(.three)
    #expect(swipe.moved(by: CGPoint(x: -60, y: 40)) == nil)
    #expect(swipe.moved(by: CGPoint(x: -90, y: 40)) == .desktopRight)
    #expect(swipe.moved(by: CGPoint(x: -200, y: 40)) == nil)
  }

  @Test("a diagonal that never gets to twice the other, or a swipe that ends before it is decided, sends nothing")
  func undecided() {
    var swipe = SystemSwipe()
    swipe.began(.three)
    #expect(swipe.moved(by: CGPoint(x: 100, y: 80)) == nil)
    #expect(swipe.moved(by: CGPoint(x: 150, y: 140)) == nil)
    swipe.began(.three)
    #expect(swipe.moved(by: CGPoint(x: 30, y: 0)) == nil)
    swipe.ended()
    #expect(swipe.moved(by: CGPoint(x: 90, y: 0)) == nil)
  }

  @Test("a swipe down after Mission Control opened sends it again to close it, and up after the app's windows the same")
  func closesWhatItOpened() {
    var swipe = SystemSwipe()
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: -80)) == .missionControl)
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: 80)) == .missionControl)
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: 80)) == .appWindows)
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: -80)) == .appWindows)
  }

  @Test("a second swipe the same way while what it opened is open sends nothing")
  func sameWayTwice() {
    var swipe = SystemSwipe()
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: -80)) == .missionControl)
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: -80)) == nil)
  }

  @Test("a pointer move or a desktop between keeps Mission Control open for the swipe down")
  func keptOpen() throws {
    var swipe = SystemSwipe()
    _ = Self.swipe(&swipe, CGPoint(x: 0, y: -80))
    swipe.sent(.pointer(try #require(Pointer(x: 10, y: 10, buttons: []))))
    _ = Self.swipe(&swipe, CGPoint(x: -80, y: 0))
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: 80)) == .missionControl)
  }

  @Test("a modifier key going down and up keeps Mission Control open for the swipe down")
  func modifierKeeps() throws {
    var swipe = SystemSwipe()
    _ = Self.swipe(&swipe, CGPoint(x: 0, y: -80))
    swipe.sent(.key(try #require(Key(code: KeyCode.leftControl, down: true, modifiers: .control))))
    swipe.sent(.key(try #require(Key(code: KeyCode.leftControl, down: false, modifiers: []))))
    #expect(Self.swipe(&swipe, CGPoint(x: 0, y: 80)) == .missionControl)
  }

  @Test("a click, a key, a let go or another key's Mission Control between makes the swipe down the app's windows")
  func forgotten() throws {
    let between: [InputMessage] = [
      .click(try #require(Click(button: 0, down: false, count: 1, x: 0, y: 0))),
      .key(try #require(Key(code: 53, down: true, modifiers: []))),
      .letGo(LetGo()),
      .systemAction(SystemActionRequest(.missionControl)),
    ]
    for message in between {
      var swipe = SystemSwipe()
      _ = Self.swipe(&swipe, CGPoint(x: 0, y: -80))
      swipe.sent(message)
      #expect(Self.swipe(&swipe, CGPoint(x: 0, y: 80)) == .appWindows)
    }
  }

  @Test("two fingers in from the right edge send Notification Center moving left, and nothing any other way")
  func rightEdge() {
    var swipe = SystemSwipe()
    swipe.began(.twoFromRightEdge)
    #expect(swipe.moved(by: CGPoint(x: -65, y: 10)) == .notificationCenter)
    for travel in [CGPoint(x: 65, y: 0), CGPoint(x: 0, y: -65), CGPoint(x: 0, y: 65)] {
      swipe.began(.twoFromRightEdge)
      #expect(swipe.moved(by: travel) == nil)
      #expect(swipe.moved(by: CGPoint(x: -200, y: 0)) == nil)
    }
  }
}
