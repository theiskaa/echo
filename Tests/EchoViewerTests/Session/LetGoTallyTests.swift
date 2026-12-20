import EchoWire
import Testing

@testable import EchoViewer

struct LetGoTallyTests {
  @Test("the Mac's word that nothing was copied is taken only as the answer to the newest let go on its way")
  func newestOnly() {
    var tally = LetGoTally()
    tally.letGo()
    tally.letGo()
    #expect(!tally.answers(NothingCopied(heard: 1)))
    #expect(tally.answers(NothingCopied(heard: 2)))
    tally.handedOver()
    #expect(tally.answers(NothingCopied(heard: 1)))
  }
}
