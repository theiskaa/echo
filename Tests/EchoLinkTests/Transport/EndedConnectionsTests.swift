import Testing

@testable import EchoLink

struct EndedConnectionsTests {
  @Test("what the shared Mac takes is weighed as it is kept, and what a viewer keeps of its own links weighs nothing")
  func weighed() {
    let kept = KeptParts(most: 100, forGood: true)
    #expect(kept.keep(0, weighing: 7))
    #expect(kept.keep(0))
    #expect(kept.bytes == 7)
    #expect(kept.count == 2)
  }

  @Test("what is kept fills as its weight passes the most, from the keeping that passes it, and only then")
  func fills() {
    let kept = KeptParts(most: 10, forGood: true)
    kept.keep(0, weighing: 10)
    #expect(!kept.filled.hasEnded)
    kept.keep(0, weighing: 1)
    #expect(kept.filled.hasEnded)
  }

  @Test("where nothing is kept for good, all is let go as it is handed over, weighs nothing and never fills")
  func lettingGo() {
    final class Part: Sendable {}
    let kept = KeptParts(most: 10, forGood: false)
    weak var gone: Part?
    do {
      let part = Part()
      gone = part
      #expect(!kept.keep(part, weighing: 11))
    }
    #expect(gone == nil)
    #expect(kept.count == 0)
    #expect(kept.bytes == 0)
    #expect(!kept.filled.hasEnded)
  }

  @Test("each part kept weighs 20 KB, past the 19 KB a part with nothing unread on it costs")
  func partWeight() {
    #expect(EndedConnections.part >= 19_000)
  }

  @Test(
    "the most kept holds four weeks of two Macs' panels asking a hundred times a day, a connection and three lanes each"
  )
  func fourWeeks() {
    let visit = 4 * EndedConnections.part
    #expect(EndedConnections.most >= 4 * 7 * 2 * 100 * visit)
  }
}
