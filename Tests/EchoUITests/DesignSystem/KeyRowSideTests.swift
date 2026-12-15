import Testing

@testable import EchoUI

struct KeyRowSideTests {
  @Test("More stands at the keys' end and every other key in the tools' card, in order")
  func places() {
    let side = KeyRowSide([.more, .spotlight, .arrows, .keyboard])
    #expect(side.fixed == [.more])
    #expect(side.tools == [.spotlight, .arrows, .keyboard])
  }

  @Test("with a hardware keyboard the arrows stand alone, and without More nothing is fixed")
  func leftOut() {
    #expect(KeyRowSide([.more, .arrows]).tools == [.arrows])
    #expect(KeyRowSide([.arrows, .keyboard]).fixed.isEmpty)
  }
}
