import CoreGraphics
import Testing

@testable import EchoUI

struct MobileBarLayoutTests {
  @Test("Disconnect is the close mark in a glass of its own beside the Mac's controls, on every width")
  func leaveApart() {
    #expect(MobileBarLayout.leaveSymbol == "xmark")
    for width: CGFloat in [375, 402, 678, 1180] {
      for oneColumn in [true, false] {
        #expect(MobileBarLayout(width: width, oneColumn: oneColumn, controls: true).leaveApart)
      }
    }
  }

  @Test("with no controls beside it, Disconnect needs no gap of its own")
  func leaveAlone() {
    #expect(!MobileBarLayout(width: 402, oneColumn: true, controls: false).leaveApart)
  }
}
