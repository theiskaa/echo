import CoreGraphics
import Testing

@testable import EchoUI

struct MobileBarLayoutTests {
  private func leave(_ width: CGFloat, oneColumn: Bool, hasControls: Bool = true) -> MobileBarLayout.Leave {
    MobileBarLayout(width: width, oneColumn: oneColumn, hasControls: hasControls)
      .leave
  }

  // The narrowest bar with room for Disconnect's words.
  private let roomy = ViewerLayout.leaveInWords

  @Test("a bar with room for Disconnect's words says them on its own, whatever stands beside it")
  func words() {
    for oneColumn in [true, false] {
      for hasControls in [true, false] {
        #expect(leave(roomy, oneColumn: oneColumn, hasControls: hasControls) == .words)
        #expect(leave(roomy - 1, oneColumn: oneColumn, hasControls: hasControls) != .words)
      }
    }
  }

  @Test("on a narrower bar Disconnect ends the group Watch or Control's button begins")
  func grouped() {
    #expect(leave(375, oneColumn: true) == .grouped)
    #expect(leave(roomy - 1, oneColumn: true) == .grouped)
  }

  @Test("with no such group on a narrower bar, Disconnect stands on its own as the close symbol")
  func symbol() {
    #expect(leave(440, oneColumn: true, hasControls: false) == .symbol)
    #expect(leave(374, oneColumn: true) == .symbol)
    #expect(leave(roomy - 1, oneColumn: false) == .symbol)
  }
}
