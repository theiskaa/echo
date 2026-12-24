import Testing

@testable import EchoUI

struct PairPageEventTests {
  @Test("Pair on a nearby Mac opens it by its row, as Open on its page does")
  func pairOpensTheMac() {
    let mac = PreviewStates.nearbyMacs.macs[0]
    #expect(mac.event == .main(.open(id: mac.id)))
  }
}
