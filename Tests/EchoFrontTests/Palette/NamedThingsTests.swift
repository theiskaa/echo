import EchoModel
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

struct NamedThingsTests {
  private static let window = MacWindow.sample(id: 7, app: "Numbers", title: "Budget")

  private static func things(_ ask: UInt32) -> MacThings {
    MacThings(ask: ask, firstOf: [window], apps: ["Numbers"])
  }

  // Open and asked, the Mac having answered.
  private static func answered() -> NamedThings {
    var named = NamedThings()
    named.want(.palette)
    _ = named.due(controlled: true)
    _ = named.heard(.things(things(1)))
    return named
  }

  @Test("the Mac is asked once as the palette opens while it is controlled, and again as control comes back")
  func asked() {
    var named = NamedThings()
    #expect(named.due(controlled: true) == nil)
    named.want(.palette)
    #expect(named.due(controlled: false) == nil)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 1, commands: true))
    #expect(named.due(controlled: true) == nil)
    #expect(named.due(controlled: false) == nil)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 2, commands: true))
  }

  @Test("an answer is kept only for the newest ask, while the palette is open and the Mac controlled")
  func kept() {
    var named = Self.answered()
    #expect(named.windows == [Self.window] && named.apps == ["Numbers"])
    named.want(nil)
    named.want(.palette)
    #expect(named.windows.isEmpty)
    _ = named.due(controlled: true)
    _ = named.heard(.things(Self.things(1)))
    #expect(named.windows.isEmpty)
    _ = named.heard(.things(Self.things(2)))
    #expect(named.windows == [Self.window])
    named.want(nil)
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
    named.want(nil)
    named.want(.palette)
    _ = named.due(controlled: true)
    _ = named.heard(.things(Self.things(2)))
    #expect(named.iconWanted(for: MacThing(kind: .app, ask: 2, number: 0)) == nil)
  }

  @Test("what was named opens once the palette has closed, but never in a session whose Mac named nothing")
  func opens() {
    let budget = MacThing(kind: .window(display: 1), ask: 1, number: 7)
    var named = NamedThings()
    named.want(.palette)
    _ = named.due(controlled: true)
    #expect(named.open(budget, called: "Budget") == nil)
    named = Self.answered()
    named.want(nil)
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

  // Where the windows have a card, which the Mac answered as control came.
  private static func listed() -> NamedThings {
    var named = NamedThings(listsWindows: true)
    _ = named.due(controlled: true)
    _ = named.heard(.things(things(1)))
    return named
  }

  @Test("where the windows have a card the Mac is asked for them as control comes, and never for its commands")
  func askedForTheCard() {
    var named = NamedThings(listsWindows: true)
    #expect(!named.namesWindows)
    #expect(named.due(controlled: false) == nil)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 1, commands: false))
    _ = named.heard(.things(Self.things(1)))
    #expect(named.namesWindows)
    named.want(.windows)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 2, commands: false))
  }

  @Test("the card opens on the windows last named, which stand until they come anew")
  func opensOnTheLast() {
    var named = Self.listed()
    named.want(.windows)
    _ = named.due(controlled: true)
    #expect(named.windows == [Self.window])
    #expect(named.answered == 1 && named.ask == 2)
    _ = named.heard(.things(MacThings(ask: 2, firstOf: [], apps: [])))
    #expect(named.windows.isEmpty)
    #expect(named.answered == 2)
  }

  @Test("the palette opens on the windows last named too, one of which opens at once, but on no app")
  func paletteOpensOnTheLast() {
    var named = Self.listed()
    named.want(.palette)
    _ = named.due(controlled: true)
    #expect(named.windows == [Self.window] && named.apps.isEmpty)
    let budget = MacThing(kind: .window(display: 1), ask: 2, number: 7)
    #expect(named.open(budget, called: "Budget") == OpenThing(ask: 2, what: .window, number: 7))
    #expect(named.app(of: budget) == "Numbers")
  }

  @Test("a menu command run once the palette has closed is kept as the latest, for the visit and past a new session")
  func commandsRun() {
    let list = [MenuCommand(menu: "File", title: "Save"), MenuCommand(menu: "Edit", title: "Copy")]
    var named = Self.listed()
    for (ask, number) in [(UInt32(2), UInt32(0)), (3, 1), (4, 0)] {
      named.want(.palette)
      _ = named.due(controlled: true)
      _ = named.heard(.things(Self.things(ask)))
      _ = named.heard(.commands(MenuCommands(ask: ask, firstOf: list)))
      named.want(nil)
      _ = named.open(MacThing(kind: .command, ask: ask, number: number), called: "")
    }
    named.sessionChanged()
    #expect(named.commandsRun == list)
  }

  @Test("no icon is asked for, or taken for an app, by a list the Mac is naming anew")
  func noIconOfAnOldList() {
    var named = Self.listed()
    named.want(.windows)
    _ = named.due(controlled: true)
    let budget = MacThing(kind: .window(display: 1), ask: 2, number: 7)
    #expect(named.iconWanted(for: budget) == nil)
    _ = named.heard(.icon(ask: 2, app: 0, nil))
    _ = named.heard(.things(Self.things(2)))
    #expect(named.iconWanted(for: budget) == AppIconWanted(ask: 2, app: 0))
  }

  @Test("the palette closing asks for nothing where the windows have a card, so what was run in it is still the newest")
  func paletteCloses() {
    var named = Self.listed()
    named.want(.palette)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 2, commands: true))
    _ = named.heard(.things(Self.things(2)))
    named.want(nil)
    #expect(named.due(controlled: true) == nil)
    #expect(named.windows == [Self.window])
  }

  @Test("a session that takes the place of one before is asked anew, the button staying meanwhile")
  func sessionChanges() {
    var named = Self.listed()
    named.sessionChanged()
    #expect(named.windows.isEmpty && named.namesWindows)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 2, commands: false))
  }

  private static let behind = MacWindow.sample(id: 9, app: "Mail", title: "Inbox")

  // Last Window touched, and pressed where `presses`, on a Mac that named its windows before.
  private static func last(presses: Bool = true) -> NamedThings {
    var named = listed()
    named.askLast()
    #expect(named.due(controlled: true) == ThingsWanted(ask: 2, commands: false))
    if presses {
      named.openLast()
      #expect(named.due(controlled: true) == nil)
    }
    return named
  }

  @Test("Last Window opens the window behind the front one, once the Mac named them for that press and never before")
  func lastWindow() {
    var named = Self.last()
    #expect(!named.opensLast)
    _ = named.heard(.things(MacThings(ask: 2, firstOf: [Self.window, Self.behind], apps: [])))
    #expect(named.opensLast)
    #expect(named.takeLast() == Self.behind)
    #expect(!named.opensLast)
    // The next press asks again, as what is in front changed.
    named.openLast()
    #expect(!named.opensLast)
    #expect(named.due(controlled: true) == ThingsWanted(ask: 3, commands: false))
    _ = named.heard(.things(MacThings(ask: 3, firstOf: [Self.behind], apps: [])))
    #expect(named.opensLast && named.takeLast() == nil)
  }

  @Test("a finger that slides off Last Window opens nothing, and one that rests has its window at the lift")
  func lastWindowTouched() {
    var named = Self.last(presses: false)
    _ = named.heard(.things(MacThings(ask: 2, firstOf: [Self.window, Self.behind], apps: [])))
    #expect(!named.opensLast)
    var rested = named
    rested.openLast()
    #expect(rested.opensLast)
    named.leaveLast()
    #expect(!named.opensLast)
  }

  @Test("a press of Last Window still waiting is forgotten as control goes, a session changes or a list opens")
  func lastWindowForgotten() {
    let changes: [(name: String, change: (inout NamedThings) -> Void)] = [
      ("control goes", { _ = $0.due(controlled: false) }), ("a session changes", { $0.sessionChanged() }),
      ("the palette opens", { $0.want(.palette) }), ("the card opens", { $0.want(.windows) }),
    ]
    for (name, change) in changes {
      var named = Self.last()
      change(&named)
      _ = named.due(controlled: true)
      _ = named.heard(.things(MacThings(ask: named.ask, firstOf: [Self.window, Self.behind], apps: [])))
      #expect(named.isAnswered && !named.opensLast, "\(name)")
    }
  }
}
