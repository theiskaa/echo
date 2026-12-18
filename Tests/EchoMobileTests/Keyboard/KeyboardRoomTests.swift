import CoreGraphics
import Testing

@testable import EchoMobile

struct KeyboardRoomTests {
  // An iPad's screen, its window filling it, and a docked keyboard across its foot.
  private let window = CGRect(x: 0, y: 0, width: 1180, height: 820)
  private let docked = CGRect(x: 0, y: 440, width: 1180, height: 380)

  @Test("another app's keyboard leaves Echo's room as it was")
  func anotherApps() {
    #expect(KeyboardRoom.height(keyboard: docked, isLocal: false, window: window, screen: window) == .zero)
  }

  @Test("Echo's own docked keyboard covers the window's foot as far as it reaches")
  func ownDocked() {
    #expect(KeyboardRoom.height(keyboard: docked, isLocal: true, window: window, screen: window) == 380)
  }

  @Test("a keyboard gone down, or one floating over the window, covers none of its foot")
  func goneOrFloating() {
    let gone = CGRect(x: 0, y: 820, width: 1180, height: 380)
    let floating = CGRect(x: 400, y: 300, width: 320, height: 260)
    #expect(KeyboardRoom.height(keyboard: gone, isLocal: true, window: window, screen: window) == .zero)
    #expect(KeyboardRoom.height(keyboard: floating, isLocal: true, window: window, screen: window) == .zero)
    #expect(KeyboardRoom.height(keyboard: .zero, isLocal: true, window: window, screen: window) == .zero)
  }

  @Test("in a window that stops above the screen's foot, only the part over the window counts")
  func windowAbove() {
    let small = CGRect(x: 0, y: 0, width: 600, height: 600)
    let screen = window.offsetBy(dx: -200, dy: 0)
    let keyboard = docked.offsetBy(dx: -200, dy: 0)
    #expect(KeyboardRoom.height(keyboard: keyboard, isLocal: true, window: small, screen: screen) == 160)
  }

  @Test("in a narrow window that runs off the screen's side, the keyboard across the screen covers its foot")
  func narrowWindowOffTheSide() {
    let narrow = CGRect(x: 0, y: 0, width: 590, height: 820)
    let screen = window.offsetBy(dx: 8, dy: 0)
    let keyboard = docked.offsetBy(dx: 8, dy: 0)
    #expect(KeyboardRoom.height(keyboard: keyboard, isLocal: true, window: narrow, screen: screen) == 380)
  }

  @Test("a hardware keyboard's bar in the screen's corner covers the window's foot where it stands over it")
  func hardwareBar() {
    let bar = CGRect(x: 900, y: 770, width: 260, height: 50)
    let beside = CGRect(x: 0, y: 0, width: 590, height: 820)
    #expect(KeyboardRoom.height(keyboard: bar, isLocal: true, window: window, screen: window) == 50)
    #expect(KeyboardRoom.height(keyboard: bar, isLocal: true, window: beside, screen: window) == .zero)
  }

  @Test("Echo's own floating keyboard is told where it covers the window, wherever it moves; a docked one isn't")
  func floating() {
    let floating = CGRect(x: 400, y: 300, width: 320, height: 260)
    let moved = floating.offsetBy(dx: 300, dy: -200)
    #expect(KeyboardRoom.floating(keyboard: floating, isLocal: true, window: window, screen: window) == floating)
    #expect(KeyboardRoom.floating(keyboard: moved, isLocal: true, window: window, screen: window) == moved)
    #expect(KeyboardRoom.floating(keyboard: docked, isLocal: true, window: window, screen: window) == nil)
    #expect(KeyboardRoom.floating(keyboard: floating, isLocal: false, window: window, screen: window) == nil)
    #expect(KeyboardRoom.floating(keyboard: .zero, isLocal: true, window: window, screen: window) == nil)
  }

  @Test("a floating keyboard over a window beside Echo's covers none of it, and over part of it only that part")
  func floatingBeside() {
    let narrow = CGRect(x: 0, y: 0, width: 590, height: 820)
    let over = CGRect(x: 700, y: 300, width: 320, height: 260)
    let edge = CGRect(x: 450, y: 300, width: 320, height: 260)
    #expect(KeyboardRoom.floating(keyboard: over, isLocal: true, window: narrow, screen: window) == nil)
    #expect(
      KeyboardRoom.floating(keyboard: edge, isLocal: true, window: narrow, screen: window)
        == CGRect(x: 450, y: 300, width: 140, height: 260)
    )
  }
}
