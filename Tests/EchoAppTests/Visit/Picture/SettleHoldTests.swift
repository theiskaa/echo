import EchoWire
import Testing

@testable import EchoApp

/// A settle held for a picture of the part it asked for.
struct SettleHoldTests {
  private let part = Region(x: 0, y: 0, width: 640, height: 400)

  @Test("a hold is let go by any generation of the part asked, from the first that may answer it on, and no other part")
  func releasedByItsPart() {
    var hold = SettleHold(asked: nil, placed: (generation: 4, region: part))
    hold.placed(StreamStarted(generation: 5, display: 1, width: 64, height: 64, region: part))
    hold.placed(StreamStarted(generation: 6, display: 1, width: 64, height: 64))
    hold.placed(StreamStarted(generation: 7, display: 1, width: 64, height: 64, region: part))
    hold.placed(StreamStarted(generation: 8, display: 1, width: 64, height: 64))
    #expect(!hold.releases(5, showing: nil))
    // A newer generation, of another part.
    #expect(!hold.releases(7, showing: part))
    #expect(hold.releases(6, showing: nil))
    #expect(hold.releases(8, showing: nil))
  }

  @Test("a hold for a part placed already is let go by that generation or a newer one of the part, never an older one")
  func releasedFromThePlaced() {
    let hold = SettleHold(asked: part, placed: (generation: 4, region: part))
    #expect(!hold.releases(3, showing: part))
    #expect(hold.releases(4, showing: part))
    #expect(hold.releases(5, showing: part))
    let unplaced = SettleHold(asked: part, placed: nil)
    #expect(unplaced.releases(1, showing: part))
  }
}
