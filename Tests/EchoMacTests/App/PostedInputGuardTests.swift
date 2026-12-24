import AppKit
import EchoLink
import Testing

@testable import EchoHost
@testable import EchoMac

struct PostedInputGuardTests {
  // The drop panel, 3 points square around (100, 100), and its window.
  private static let panel = CGRect(x: 98.5, y: 98.5, width: 3, height: 3)
  private static let window = 42

  private func event(tagged: Bool, at location: CGPoint = .zero) throws -> CGEvent {
    let event = try #require(CGEvent(source: nil))
    event.setIntegerValueField(.eventSourceUserData, value: tagged ? InputTag.value : 0)
    event.location = location
    return event
  }

  // A window that keeps what reaches it.
  private final class Reached: NSWindow {
    var events: [NSEvent.EventType] = []

    override func sendEvent(_ event: NSEvent) {
      events.append(event.type)
    }
  }

  @MainActor
  @Test("Echo's windows drop posted input whether or not this copy shares, and only the person's own is told as theirs")
  func dropsUnshared() throws {
    let window = Reached(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let press = try NSEvent.mouse(.leftMouseDown, at: .zero, in: window)
    let tagged = try #require(press.cgEvent)
    tagged.setIntegerValueField(.eventSourceUserData, value: InputTag.value)
    let posted = try #require(NSEvent(cgEvent: tagged))
    // Made as a copy launches, with nothing said of sharing.
    var own: [NSEvent.EventType] = []
    let guarding = PostedInputGuard(opening: DropOpening(), own: { own.append($0.type) }, clicked: { _ in })
    withExtendedLifetime(guarding) {
      NSApplication.shared.sendEvent(posted)
      #expect(window.events.isEmpty)
      #expect(own.isEmpty)
      NSApplication.shared.sendEvent(press)
      #expect(window.events == [.leftMouseDown])
      #expect(own == [.leftMouseDown])
    }
  }

  @Test("an event Echo posted is dropped on its way into Echo; the person's own passes")
  func drops() throws {
    let closed = DropOpening()
    #expect(PostedInputGuard.decide(.leftMouseDown, try event(tagged: true), window: nil, opening: closed) == .drop)
    #expect(PostedInputGuard.decide(.keyDown, try event(tagged: false), window: nil, opening: closed) == .pass)
  }

  @Test("a tap macOS turned off is turned back on")
  func resumes() throws {
    let closed = DropOpening()
    let person = try event(tagged: false)
    let posted = try event(tagged: true)
    #expect(PostedInputGuard.decide(.tapDisabledByTimeout, person, window: nil, opening: closed) == .resume)
    #expect(PostedInputGuard.decide(.tapDisabledByUserInput, posted, window: nil, opening: closed) == .resume)
  }

  @Test("only a click Echo drops is told, not a key, a move or a release")
  func tellsClicks() {
    #expect(PostedInputGuard.tells(.leftMouseDown))
    #expect(PostedInputGuard.tells(.rightMouseDown))
    #expect(!PostedInputGuard.tells(.leftMouseUp))
    #expect(!PostedInputGuard.tells(.mouseMoved))
    #expect(!PostedInputGuard.tells(.keyDown))
  }

  @Test("a posted event reaches the drop panel only during a drop Echo began")
  func dropPanel() throws {
    let opening = DropOpening()
    let press = try event(tagged: true, at: CGPoint(x: 100, y: 100))
    #expect(PostedInputGuard.decide(.leftMouseDown, press, window: nil, opening: opening) == .drop)
    opening.open(Self.panel, window: Self.window)
    #expect(PostedInputGuard.decide(.leftMouseDown, press, window: nil, opening: opening) == .pass)
    #expect(PostedInputGuard.decide(.leftMouseDragged, try event(tagged: true), window: nil, opening: opening) == .pass)
    #expect(PostedInputGuard.decide(.leftMouseUp, try event(tagged: true), window: nil, opening: opening) == .pass)
    opening.close(window: Self.window)
    #expect(PostedInputGuard.decide(.leftMouseUp, try event(tagged: true), window: nil, opening: opening) == .drop)
  }

  @Test("during a drop, a posted press anywhere but the panel, a key, another button or a scroll is still dropped")
  func neverAnotherWindow() throws {
    let opening = DropOpening()
    opening.open(Self.panel, window: Self.window)
    let elsewhere = try event(tagged: true, at: CGPoint(x: 400, y: 300))
    let inside = try event(tagged: true, at: CGPoint(x: 100, y: 100))
    #expect(PostedInputGuard.decide(.leftMouseDown, elsewhere, window: nil, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.rightMouseDown, inside, window: nil, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.otherMouseDown, inside, window: nil, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.keyDown, inside, window: nil, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.scrollWheel, inside, window: nil, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.mouseMoved, inside, window: nil, opening: opening) == .drop)
  }

  @Test("a drop's opening lets nothing in after a second, even if it was never closed")
  func atMostASecond() {
    let open = DropOpening.State(panel: Self.panel, window: Self.window, until: 5_000)
    let inside = CGPoint(x: 100, y: 100)
    #expect(DropOpening.admits(.leftMouseDown, at: inside, window: Self.window, open, now: 5_000))
    #expect(!DropOpening.admits(.leftMouseDown, at: inside, window: Self.window, open, now: 5_001))
    #expect(!DropOpening.admits(.leftMouseUp, at: inside, window: Self.window, open, now: 5_001))
    #expect(DropOpening.longest == 1_000_000_000)
  }

  @Test("during a drop, a posted press inside the panel's place that goes to another window is dropped")
  func onlyThePanelsWindow() throws {
    let opening = DropOpening()
    opening.open(Self.panel, window: Self.window)
    let press = try event(tagged: true, at: CGPoint(x: 100, y: 100))
    #expect(PostedInputGuard.decide(.leftMouseDown, press, window: Self.window + 1, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.leftMouseDown, press, window: Self.window, opening: opening) == .pass)
  }

  @Test("once the panel had its press, a second posted press is dropped, though the drop still runs")
  func onePress() throws {
    let opening = DropOpening()
    opening.open(Self.panel, window: Self.window)
    opening.pressed(window: Self.window)
    let press = try event(tagged: true, at: CGPoint(x: 100, y: 100))
    #expect(PostedInputGuard.decide(.leftMouseDown, press, window: Self.window, opening: opening) == .drop)
    #expect(PostedInputGuard.decide(.leftMouseUp, press, window: nil, opening: opening) == .pass)
  }

  @Test("a drop that ends closes only its own opening, never a newer drop's")
  func closesItsOwn() throws {
    let opening = DropOpening()
    opening.open(Self.panel, window: Self.window + 1)
    opening.close(window: Self.window)
    opening.pressed(window: Self.window)
    let press = try event(tagged: true, at: CGPoint(x: 100, y: 100))
    #expect(PostedInputGuard.decide(.leftMouseDown, press, window: Self.window + 1, opening: opening) == .pass)
  }
}
