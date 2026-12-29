import EchoModel
import EchoWire
import Testing

@testable import EchoFront

struct NamedThingsTests {
  private static let window = MacWindow(id: 7, display: 1, app: "Numbers", title: "Budget")

  private static func things(_ ask: UInt32) -> MacThings {
    MacThings(ask: ask, firstOf: [window], apps: ["Numbers"])
  }

  // Open and asked, the Mac having answered.
  private static func answered() -> NamedThings {
    var named = NamedThings()
    named.want(true)
    _ = named.due(controlled: true)
    _ = named.heard(.things(things(1)))
    return named
  }

  @Test("the Mac is asked once as the palette opens while it is controlled, and again as control comes back")
  func asked() {
    var named = NamedThings()
    #expect(named.due(controlled: true) == nil)
    named.want(true)
    #expect(named.due(controlled: false) == nil)
    #expect(named.due(controlled: true) == 1)
    #expect(named.due(controlled: true) == nil)
    #expect(named.due(controlled: false) == nil)
    #expect(named.due(controlled: true) == 2)
  }

  @Test("an answer is kept only for the newest ask, while the palette is open and the Mac controlled")
  func kept() {
    var named = Self.answered()
    #expect(named.windows == [Self.window] && named.apps == ["Numbers"])
    named.want(true)
    #expect(named.windows.isEmpty)
    _ = named.due(controlled: true)
    _ = named.heard(.things(Self.things(1)))
    #expect(named.windows.isEmpty)
    _ = named.heard(.things(Self.things(2)))
    #expect(named.windows == [Self.window])
    named.want(false)
    _ = named.heard(.things(Self.things(2)))
    #expect(named.windows.isEmpty)
  }

  @Test("an icon is asked for by its app's place, a window's by its app's name, once, and stays as the palette closes")
  func icons() {
    var named = Self.answered()
    let app = MacThing(kind: .app, ask: 1, number: 0)
    let budget = MacThing(kind: .window(display: 1), ask: 1, number: 7)
    #expect(named.iconWanted(for: app) == AppIconWanted(ask: 1, app: 0))
    #expect(named.iconWanted(for: budget) == AppIconWanted(ask: 1, app: 0))
    #expect(named.iconWanted(for: MacThing(kind: .command, ask: 1, number: 0)) == nil)
    #expect(named.iconWanted(for: MacThing(kind: .app, ask: 9, number: 0)) == nil)
    // The Mac has none: not asked for again, the next time the palette opens neither.
    _ = named.heard(.icon(ask: 1, app: 0, nil))
    #expect(named.iconWanted(for: app) == nil)
    named.want(false)
    named.want(true)
    _ = named.due(controlled: true)
    _ = named.heard(.things(Self.things(2)))
    #expect(named.iconWanted(for: MacThing(kind: .app, ask: 2, number: 0)) == nil)
  }

  @Test("what was named opens once the palette has closed, but never in a session whose Mac named nothing")
  func opens() {
    let budget = MacThing(kind: .window(display: 1), ask: 1, number: 7)
    var named = NamedThings()
    named.want(true)
    _ = named.due(controlled: true)
    #expect(named.open(budget, called: "Budget") == nil)
    named = Self.answered()
    named.want(false)
    #expect(named.open(budget, called: "Budget") == OpenThing(ask: 1, what: .window, number: 7))
    named.sessionChanged()
    #expect(named.open(budget, called: "Budget") == nil)
  }

  @Test("what the Mac didn't open is told by the name the person chose, once, and nothing for another ask")
  func notOpened() {
    var named = Self.answered()
    _ = named.open(MacThing(kind: .app, ask: 1, number: 0), called: "Numbers")
    // Something else was opened since, as an app that fails says so seconds later.
    _ = named.open(MacThing(kind: .app, ask: 2, number: 0), called: "Safari")
    #expect(named.heard(.notOpened(ThingNotOpened(ask: 9))) == nil)
    #expect(named.heard(.notOpened(ThingNotOpened(ask: 1))) == "Numbers")
    #expect(named.heard(.notOpened(ThingNotOpened(ask: 1))) == nil)
  }
}
