import Testing

@testable import EchoUI

struct ViewerModeTests {
  @Test("choosing a mode sends its own event, and the one button for both sends the other's")
  func events() {
    #expect(ViewerMode.watching.event == .watch)
    #expect(ViewerMode.controlling.event == .control)
    #expect(ViewerMode.watching.other.event == .control)
    #expect(ViewerMode.controlling.other.event == .watch)
  }
}
