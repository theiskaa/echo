import Testing

@testable import EchoUI

struct ThresholdTests {
  @Test("a measure held near a threshold never flips: it rises at the line, and falls only its room under it")
  func neverFlips() {
    let fit = Threshold(risesAt: 700, room: 12)
    #expect(fit.isAbove(700, wasAbove: false))
    #expect(!fit.isAbove(699, wasAbove: false))
    #expect(fit.isAbove(688, wasAbove: true))
    #expect(!fit.isAbove(687, wasAbove: true))
  }
}
