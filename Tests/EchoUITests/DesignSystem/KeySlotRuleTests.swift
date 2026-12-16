import Testing

@testable import EchoUI

struct KeySlotRuleTests {
  // One case the window meets.
  private struct Case {
    var keys: Bool
    var watching: Bool
    var controlling: Bool
    var underBar: Bool
    var up: Bool
    var deck: Bool
  }

  // Every case the window meets: the row wanted or not, as a hardware keyboard or Never takes it away; watching a Mac
  // the person may control, controlling one, or a Mac that lets this device only watch; under the bar or beside the
  // rail, either side and either way the device is turned; Echo's keyboard up or not; and a pad under the picture or
  // none, as on a phone, an iPad, a window one column wide or a Duo.
  private static var cases: [Case] {
    let both = [false, true]
    let modes = [(false, false), (true, false), (false, true)]
    return both.flatMap { keys in
      modes.flatMap { mode in
        both.flatMap { underBar in
          both.flatMap { up in
            both.map { deck in
              Case(keys: keys, watching: mode.0, controlling: mode.1, underBar: underBar, up: up, deck: deck)
            }
          }
        }
      }
    }
  }

  private func slot(_ item: Case) -> KeySlot {
    KeySlotRule.slot(
      keys: item.keys,
      watching: item.watching,
      controlling: item.controlling,
      underBar: item.underBar,
      keyboardUp: item.up,
      deck: item.deck
    )
  }

  private func slot(
    keys: Bool = false,
    watching: Bool = false,
    controlling: Bool = false,
    underBar: Bool = true,
    up: Bool = false,
    deck: Bool = false
  ) -> KeySlot {
    slot(Case(keys: keys, watching: watching, controlling: controlling, underBar: underBar, up: up, deck: deck))
  }

  @Test("under the bar a Mac the person may control keeps the keys row's place alike watching and controlling")
  func equalAcrossModes() {
    let watching = slot(watching: true)
    #expect(watching == KeySlot(take: .slot, stands: true, row: false, empty: false, stripOver: true))
    #expect(slot(keys: true, controlling: true).stands)
    #expect(slot(controlling: true).stands)
  }

  @Test("the row going for a hardware keyboard or with Never keeps its place empty while the person controls")
  func rowAway() {
    #expect(slot(controlling: true) == KeySlot(take: nil, stands: true, row: false, empty: true, stripOver: false))
  }

  @Test("over a trackpad the place is the row's alone, and Take Control stands on the pad while watching")
  func deck() {
    for keys in [false, true] {
      #expect(slot(keys: keys, controlling: true, deck: true).stands == keys)
      let watching = slot(keys: keys, watching: true, deck: true)
      #expect(watching.stands == keys)
      #expect(watching.take == .deck)
      #expect(!watching.empty)
    }
  }

  @Test("beside the rail the place is the row's alone, which comes with Echo's keyboard; the rail holds Take Control")
  func besideRail() {
    for up in [false, true] {
      let controlling = slot(keys: true, controlling: true, underBar: false, up: up)
      #expect(controlling.stands == up)
      #expect(controlling.row == up)
      #expect(!slot(controlling: true, underBar: false, up: up).stands)
      #expect(slot(watching: true, underBar: false, up: up).take == .rail)
    }
  }

  @Test("a Mac that lets this device only watch has no place for keys and no Take Control")
  func watchOnly() {
    #expect(slot() == KeySlot(take: nil, stands: false, row: false, empty: false, stripOver: true))
  }

  @Test("Take Control stands in exactly one place whenever it is offered, and nowhere otherwise")
  func exactlyOne() {
    for item in Self.cases {
      let decided = slot(item)
      #expect((decided.take != nil) == item.watching)
      let places = [decided.take == .slot && decided.stands, decided.take == .deck, decided.take == .rail]
      #expect(places.filter { $0 }.count == (item.watching ? 1 : 0))
    }
  }

  @Test("the place, the row in it, its emptiness and the strip agree with the window's earlier rules in every case")
  func agreesWithTheWindow() {
    for item in Self.cases {
      let decided = slot(item)
      let row = item.keys && (item.underBar || item.up)
      let controllable = item.watching || item.controlling
      let stands = row || controllable && item.underBar && !item.deck
      let bar = item.underBar && item.watching
      let deckTakes = bar && item.deck
      let empty = stands && !row && (!bar || deckTakes)
      #expect(decided.row == row)
      #expect(decided.stands == stands)
      #expect(decided.empty == empty)
      #expect(decided.stripOver == !empty)
      #expect((decided.take == .slot) == (bar && !deckTakes))
      #expect((decided.take == .deck) == deckTakes)
    }
  }
}
