import EchoWire
import Testing

@testable import EchoMobile

struct PointerButtonTests {
  @Test("the primary, secondary and middle buttons UIKit says are pressed are the wire's 0, 1 and 2")
  func buttons() {
    #expect(PointerButton.wire(1) == Click.primary)
    #expect(PointerButton.wire(2) == Click.secondary)
    #expect(PointerButton.wire(4) == Click.middle)
    #expect(PointerButton.wire(3) == Click.primary)
  }
}
