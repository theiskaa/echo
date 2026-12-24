import Testing

@testable import EchoUI

struct KeySlotRuleTests {
  // One case the window meets.
  private struct Case {
    var keys: Bool
    var watching: Bool
    var underBar: Bool
    var up: Bool
    var deck: Bool
  }

  // Every case the window meets: the row wanted or not, as a hardware keyboard or Never takes it away; Take Control at
  // hand while watching a Mac the person may control, or not, as while controlling or watching a Mac that lets this
  // device only watch; under the bar or beside the rail, either side and either way the device is turned; Echo's
  // keyboard up or not; and a pad under the picture or none, as on a phone, an iPad, a window one column wide or a
  // Duo.
  private static var cases: [Case] {
    let both = [false, true]
    return both.flatMap { keys in
      both.flatMap { watching in
        both.flatMap { underBar in
          both.flatMap { up in
            both.map { deck in
              Case(keys: keys, watching: watching, underBar: underBar, up: up, deck: deck)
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
      underBar: item.underBar,
      keyboardUp: item.up,
      deck: item.deck
    )
  }

  private func slot(
    keys: Bool = false,
    watching: Bool = false,
    underBar: Bool = true,
    up: Bool = false,
    deck: Bool = false
  ) -> KeySlot {
    slot(Case(keys: keys, watching: watching, underBar: underBar, up: up, deck: deck))
  }

  @Test("under the bar the keys row's place stands with the watching bar, the row or nothing in it, so nothing moves")
  func placeAlwaysStands() {
    let watching = slot(watching: true)
    #expect(watching == KeySlot(take: .slot, stands: true, keys: nil, stripOver: true, watchedPad: false))
    #expect(slot(keys: true).stands)
    #expect(slot() == KeySlot(take: nil, stands: true, keys: nil, stripOver: false, watchedPad: nil))
  }

  @Test("beside the rail nothing stands at the foot while watching, though the command palette's keyboard is up")
  func railWatching() {
    let watching = slot(keys: true, watching: true, underBar: false, up: true)
    #expect(watching.take == .rail)
    #expect(!watching.stands)
    #expect(!watching.row)
  }

  @Test("over a trackpad Take Control stands in the row's place, or on the pad with no row, so taking it moves nothing")
  func deck() {
    for keys in [false, true] {
      let controlling = slot(keys: keys, deck: true)
      let watching = slot(keys: keys, watching: true, deck: true)
      #expect(controlling.stands == keys)
      #expect(watching.stands == keys)
      #expect(watching.take == (keys ? .slot : .deck))
      #expect(!watching.row)
      #expect(watching.stripOver)
      #expect(watching.watchedPad == true)
      #expect(controlling.watchedPad == nil)
    }
  }

  @Test("beside the rail the place is the row's alone, which comes with Echo's keyboard; the rail holds Take Control")
  func besideRail() {
    for up in [false, true] {
      let controlling = slot(keys: true, underBar: false, up: up)
      #expect(controlling.stands == up)
      #expect(controlling.row == up)
      #expect(!slot(underBar: false, up: up).stands)
      #expect(slot(watching: true, underBar: false, up: up).take == .rail)
    }
  }

  @Test("the keys are in the row under the bar, on the rail until Echo's keyboard comes, and nowhere while watching")
  func whereTheKeysStand() {
    #expect(slot(keys: true).keys == .row)
    #expect(slot(keys: true, underBar: false).keys == .rail)
    #expect(slot(keys: true, underBar: false, up: true).keys == .row)
    for item in Self.cases where item.watching || !item.keys {
      #expect(slot(item).keys == nil)
    }
  }

  @Test("a quick second tap on Take Control is the trackpad's on it, and under a picture that may be the pad itself")
  func takesOnPad() {
    #expect(slot(watching: true, deck: true).takesOnPad)
    for keys in [false, true] {
      #expect(slot(keys: keys, watching: true).takesOnPad)
      #expect(!slot(keys: keys, watching: true, underBar: false).takesOnPad)
    }
    #expect(!slot(keys: true, watching: true, deck: true).takesOnPad)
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

  @Test("the strip of typed text stands in the place only while the place stands under the bar with nothing in it")
  func stripOverAllButAnEmptyPlace() {
    #expect(!slot().stripOver)
    #expect(!slot(up: true).stripOver)
    #expect(slot(keys: true).stripOver)
    #expect(slot(watching: true).stripOver)
    #expect(slot(deck: true).stripOver)
    #expect(slot(underBar: false).stripOver)
    #expect(slot(keys: true, underBar: false, up: true).stripOver)
  }
}
