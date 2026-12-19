import Testing

@testable import EchoUI

struct PairPageEventTests {
  @Test("Pair on a nearby Mac opens it by its row, as Open on its page does")
  func pairOpensTheMac() {
    let studio = PreviewStates.nearbyMacs.macs[0]
    #expect(studio.event == .main(.open(id: studio.id)))
  }

  @Test("the card's button brings up the code in Settings' sheet, or turns sharing on while this Mac isn't shared")
  func cardButton() {
    #expect(PreviewStates.pairCard.action?.event == .panel(.pairCode))
    #expect(PreviewStates.pairCardSharingOff.action?.event == .panel(.share(true)))
  }

  @Test("the note's link looks again, and there is none while there is no key")
  func noteLink() {
    #expect(PreviewStates.pairPageNone.nearby.note?.action?.event == .main(.lookAgain))
    #expect(PreviewStates.nearbyNoKey.action == nil)
    #expect(PreviewStates.nearbySearching.action == nil)
  }
}
