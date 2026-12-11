import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct KeyboardRoomTests {
  // An iPad's screen, its window filling it, and a docked keyboard across its foot.
  private let window = CGRect(x: 0, y: 0, width: 1180, height: 820)
  private let docked = CGRect(x: 0, y: 440, width: 1180, height: 380)
  private let gap = MainLayout.keyboardGap

  @Test("another app's keyboard leaves Echo's room as it was")
  func anotherApps() {
    #expect(KeyboardRoom.height(keyboard: docked, isLocal: false, window: window, screen: window) == .zero)
  }

  @Test("Echo's own docked keyboard takes the window's foot as far as it reaches, and a gap over it for the keys row")
  func ownDocked() {
    #expect(KeyboardRoom.height(keyboard: docked, isLocal: true, window: window, screen: window) == 380 + gap)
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
    #expect(KeyboardRoom.height(keyboard: keyboard, isLocal: true, window: small, screen: screen) == 160 + gap)
  }

  @Test("in a narrow window that runs off the screen's side, the keyboard across the screen covers its foot")
  func narrowWindowOffTheSide() {
    let narrow = CGRect(x: 0, y: 0, width: 590, height: 820)
    let screen = window.offsetBy(dx: 8, dy: 0)
    let keyboard = docked.offsetBy(dx: 8, dy: 0)
    #expect(KeyboardRoom.height(keyboard: keyboard, isLocal: true, window: narrow, screen: screen) == 380 + gap)
  }

  @Test("a hardware keyboard's bar in the screen's corner covers the window's foot where it stands over it")
  func hardwareBar() {
    let bar = CGRect(x: 900, y: 770, width: 260, height: 50)
    let beside = CGRect(x: 0, y: 0, width: 590, height: 820)
    #expect(KeyboardRoom.height(keyboard: bar, isLocal: true, window: window, screen: window) == 50 + gap)
    #expect(KeyboardRoom.height(keyboard: bar, isLocal: true, window: beside, screen: window) == .zero)
  }
}
