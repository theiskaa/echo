import CoreGraphics
import Testing

@testable import EchoMobile

struct KeyboardRoomTests {
  // An iPad's screen, its window filling it, and a docked keyboard across its foot.
  private let window = CGRect(x: 0, y: 0, width: 1180, height: 820)
  private let docked = CGRect(x: 0, y: 440, width: 1180, height: 380)

  @Test("another app's keyboard leaves Echo's room as it was")
  func anotherApps() {
    #expect(KeyboardRoom.height(keyboard: docked, isLocal: false, window: window) == .zero)
  }

  @Test("Echo's own docked keyboard covers the window's foot as far as it reaches")
  func ownDocked() {
    #expect(KeyboardRoom.height(keyboard: docked, isLocal: true, window: window) == 380)
  }

  @Test("a keyboard gone down, or one floating over the window, covers none of its foot")
  func goneOrFloating() {
    let gone = CGRect(x: 0, y: 820, width: 1180, height: 380)
    let floating = CGRect(x: 400, y: 300, width: 320, height: 260)
    #expect(KeyboardRoom.height(keyboard: gone, isLocal: true, window: window) == .zero)
    #expect(KeyboardRoom.height(keyboard: floating, isLocal: true, window: window) == .zero)
    #expect(KeyboardRoom.height(keyboard: .zero, isLocal: true, window: window) == .zero)
  }

  @Test("in a window that stops above the screen's foot, only the part over the window counts")
  func windowAbove() {
    let small = CGRect(x: 0, y: 0, width: 600, height: 600)
    #expect(KeyboardRoom.height(keyboard: docked.offsetBy(dx: -200, dy: 0), isLocal: true, window: small) == 160)
  }
}
