import EchoWire
import Testing

@testable import EchoMobile

struct PointerButtonTests {
  @Test("a press with no button, as a trackpad's tap to click, is the primary button's")
  func tapToClick() {
    #expect(PointerButton.wire(0) == Click.primary)
  }

  @Test("the primary, secondary and middle buttons UIKit says are pressed are the wire's 0, 1 and 2")
  func buttons() {
    #expect(PointerButton.wire(1) == Click.primary)
    #expect(PointerButton.wire(2) == Click.secondary)
    #expect(PointerButton.wire(4) == Click.middle)
  }

  @Test("with the primary among the buttons the press is the primary's, and any other is the lowest pressed")
  func others() {
    #expect(PointerButton.wire(3) == Click.primary)
    #expect(PointerButton.wire(6) == Click.secondary)
    #expect(PointerButton.wire(8) == 3)
    #expect(PointerButton.wire(24) == 3)
  }
}
