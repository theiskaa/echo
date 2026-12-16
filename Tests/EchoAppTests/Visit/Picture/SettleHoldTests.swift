import EchoWire
import Testing

@testable import EchoApp

/// A settle held for the picture it asked for.
struct SettleHoldTests {
  private let part = Region(x: 0, y: 0, width: 640, height: 400)

  @Test("a hold takes the generation placed for its ask, or the first started of the part asked, and no other")
  func takesItsGeneration() {
    var hold = SettleHold(asked: nil, placed: (generation: 4, region: part))
    #expect(!hold.releases(4))
    hold.placed(StreamStarted(generation: 5, display: 1, width: 64, height: 64, region: part))
    #expect(!hold.releases(5))
    hold.placed(StreamStarted(generation: 6, display: 1, width: 64, height: 64))
    hold.placed(StreamStarted(generation: 7, display: 1, width: 64, height: 64))
    #expect(hold.releases(6))
    #expect(!hold.releases(7))
    let placed = SettleHold(asked: part, placed: (generation: 4, region: part))
    #expect(placed.releases(4))
  }
}
