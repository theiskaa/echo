import Testing

@testable import EchoLink

struct EndedConnectionsTests {
  @Test("what the shared Mac takes is weighed as it is kept, and what a viewer keeps of its own links is not")
  func weighed() {
    let before = EndedConnections.bytes
    EndedConnections.keep(0, weighing: 7)
    #expect(EndedConnections.bytes >= before + 7)
    EndedConnections.keep(0)
    #expect(EndedConnections.count > 0)
  }

  @Test("the shared Mac stops only past the most it keeps")
  func pastMost() {
    #expect(!EndedConnections.isPast(EndedConnections.most))
    #expect(EndedConnections.isPast(EndedConnections.most + 1))
  }

  @Test(
    "the most kept holds six weeks of two Macs' panels asking a hundred times a day, a connection and three lanes each"
  )
  func sixWeeks() {
    let visit = EndedConnections.connection + 3 * EndedConnections.stream
    #expect(EndedConnections.most >= 6 * 7 * 2 * 100 * visit)
  }
}
