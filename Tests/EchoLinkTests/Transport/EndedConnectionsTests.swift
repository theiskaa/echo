import Testing

@testable import EchoLink

struct EndedConnectionsTests {
  @Test("what the shared Mac takes is weighed as it is kept, and what a viewer keeps of its own links weighs nothing")
  func weighed() {
    let kept = KeptParts(most: 100)
    kept.keep(0, weighing: 7)
    kept.keep(0)
    #expect(kept.bytes == 7)
    #expect(kept.count == 2)
  }

  @Test("what is kept fills as its weight passes the most, from the keeping that passes it, and only then")
  func fills() {
    let kept = KeptParts(most: 10)
    kept.keep(0, weighing: 10)
    #expect(!kept.filled.hasEnded)
    kept.keep(0, weighing: 1)
    #expect(kept.filled.hasEnded)
  }

  @Test(
    "the most kept holds six weeks of two Macs' panels asking a hundred times a day, a connection and three lanes each"
  )
  func sixWeeks() {
    let visit = EndedConnections.connection + 3 * EndedConnections.stream
    #expect(EndedConnections.most >= 6 * 7 * 2 * 100 * visit)
  }
}
