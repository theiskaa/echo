import Testing

@testable import EchoLink

struct DatagramsQUICTests {
  @Test("a datagram goes unless the connection says it carries less, and one that says nothing refuses none")
  func fits() {
    #expect(Datagrams.fits(1_000, in: 1_000))
    #expect(!Datagrams.fits(1_001, in: 1_000))
    #expect(Datagrams.fits(1_001, in: 0))
    #expect(Datagrams.fits(1_001, in: nil))
  }
}
