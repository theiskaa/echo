import CoreGraphics
import Testing

@testable import EchoMobile

struct KeyboardShownTests {
  // An iPad's screen.
  private let screen = CGRect(x: 0, y: 0, width: 1180, height: 820)

  @Test("only the bar a hardware keyboard leaves, in the screen's corner, says one is attached")
  func bar() {
    let bar = CGRect(x: 900, y: 770, width: 260, height: 50)
    #expect(KeyboardShown.hardwareKeyboard(keyboard: bar, isLocal: true, screen: screen) == true)
  }

  @Test("a letters keyboard, docked or floating, says none is attached")
  func letters() {
    let docked = CGRect(x: 0, y: 440, width: 1180, height: 380)
    let floating = CGRect(x: 400, y: 300, width: 320, height: 260)
    #expect(KeyboardShown.hardwareKeyboard(keyboard: docked, isLocal: true, screen: screen) == false)
    #expect(KeyboardShown.hardwareKeyboard(keyboard: floating, isLocal: true, screen: screen) == false)
  }

  @Test("another app's keyboard, one gone below the screen, or none says nothing")
  func nothing() {
    let bar = CGRect(x: 900, y: 770, width: 260, height: 50)
    let gone = CGRect(x: 0, y: 820, width: 1180, height: 380)
    #expect(KeyboardShown.hardwareKeyboard(keyboard: bar, isLocal: false, screen: screen) == nil)
    #expect(KeyboardShown.hardwareKeyboard(keyboard: gone, isLocal: true, screen: screen) == nil)
    #expect(KeyboardShown.hardwareKeyboard(keyboard: .zero, isLocal: true, screen: screen) == nil)
  }
}
