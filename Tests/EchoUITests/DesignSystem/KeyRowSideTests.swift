import Testing

@testable import EchoUI

struct KeyRowSideTests {
  @Test("More stands at the keys' end, the Keyboard key in its circle, and every other key in the tools' card in order")
  func places() {
    let side = KeyRowSide([.more, .spotlight, .arrows, .keyboard])
    #expect(side.fixed == [.more])
    #expect(side.tools == [.spotlight, .arrows])
    #expect(side.circle == .keyboard)
  }

  @Test("with a hardware keyboard there is no circle, and with the arrows hidden no tools")
  func leftOut() {
    #expect(KeyRowSide([.more, .arrows]).circle == nil)
    #expect(KeyRowSide([.more, .keyboard]).tools.isEmpty)
    #expect(KeyRowSide([]).fixed.isEmpty)
  }
}
