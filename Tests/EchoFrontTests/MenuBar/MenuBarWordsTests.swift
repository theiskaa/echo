import Testing

@testable import EchoFront

struct MenuBarWordsTests {
  @Test("the control shortcut while watching says Take Control")
  func takeControl() {
    #expect(MenuBarWords.takeControl == "Take Control")
  }
}
