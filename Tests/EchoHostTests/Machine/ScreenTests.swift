import Testing

@testable import EchoHost

struct ScreenTests {
  @Test("a viewport for a display that has gone shows the main display, listed first, rather than stopping")
  func goneDisplay() {
    #expect(Screen.pick(2, from: [7, 2], number: { $0 }) == 2)
    #expect(Screen.pick(9, from: [7, 2], number: { $0 }) == 7)
    #expect(Screen.pick(9, from: [UInt32](), number: { $0 }) == nil)
  }
}
