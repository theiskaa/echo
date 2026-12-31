import CoreGraphics
import Testing

@testable import EchoUI

@MainActor
struct RailUseTests {
  @Test("a key is held from its landing to its lift, and only a press by no finger counts as a use of its own")
  func heldAndUsed() {
    let use = RailUse()
    use.note(.landed(.shift))
    use.note(.press(.arrows))
    use.note(.moved(.arrows, .zero))
    #expect(use.held == [.shift, .arrows])
    use.note(.lift(.arrows))
    use.note(.cancel(.shift))
    #expect(use.held.isEmpty)
    #expect(use.uses == 0)
    use.note(.activate(.escape))
    use.note(.showCommands)
    #expect(use.uses == 2)
  }
}
