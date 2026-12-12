import CoreGraphics
import Testing

@testable import EchoUI

struct MobileBarLayoutTests {
  @Test("a bar with room for Disconnect's words says them, and a narrower one shows the close symbol")
  func leave() {
    for oneColumn in [true, false] {
      let roomy = MobileBarLayout(width: ViewerLayout.leaveInWords, oneColumn: oneColumn)
      let narrower = MobileBarLayout(width: ViewerLayout.leaveInWords - 1, oneColumn: oneColumn)
      #expect(roomy.leave == .words)
      #expect(narrower.leave == .symbol)
    }
  }
}
