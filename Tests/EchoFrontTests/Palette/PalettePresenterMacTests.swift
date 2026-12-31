import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct PalettePresenterMacTests {
  private static let windows: [MacWindow] = [
    .sample(id: 41, app: "Safari", title: "Winter in Alpstein"),
    .sample(id: 42, display: 2, app: "Notes", title: "Packing list"),
  ]
  private static let commands = [
    MenuCommand(menu: "File", title: "Close Window", keys: "⌘W"),
    MenuCommand(menu: "File › Export To", title: "PDF…"),
  ]

  // What a Mac names to an open palette.
  private static func named(windows: [MacWindow] = windows, apps: [String] = ["Notes", "Safari"]) -> NamedThings {
    var named = NamedThings()
    named.want(.palette)
    _ = named.due(controlled: true)
    _ = named.heard(.things(MacThings(ask: 1, firstOf: windows, apps: apps)))
    _ = named.heard(.commands(MenuCommands(ask: 1, firstOf: commands)))
    return named
  }

  private static func rows(
    _ query: String,
    named: NamedThings = named(),
    standing: PaletteStanding = .controlling,
    recents: [PaletteAction] = [],
    apps: [String] = []
  ) -> [PaletteRow] {
    state(query, named: named, standing: standing, recents: recents, apps: apps).rows
  }

  // `shown` is the display shown, `apps` those opened lately on the Mac.
  private static func state(
    _ query: String,
    named: NamedThings = named(),
    standing: PaletteStanding = .controlling,
    shown: UInt32? = nil,
    recents: [PaletteAction] = [],
    apps: [String] = []
  ) -> PaletteState {
    let viewer = ViewerMenuState(
      connected: true,
      canControl: true,
      controlling: standing == .controlling,
      showsStats: false,
      scale: .fit,
      scales: true,
      sends: true
    )
    let visit = PaletteVisit(
      name: "Studio",
      standing: standing,
      viewer: viewer,
      shownDisplay: shown,
      leave: "Disconnect",
      named: named
    )
    let shortcut = ControlShortcut(keyCode: KeyCode.slash, character: "/", modifiers: .command)
    let facts = PaletteFacts(
      here: .iPhone,
      visit: visit,
      items: nil,
      shortcut: shortcut,
      showsKeys: true,
      recents: recents,
      openedApps: apps,
      query: query
    )
    return PalettePresenter.state(facts)
  }

  // What the rows of the Mac's things run, Echo's own left out.
  private static func macs(
    _ query: String,
    named: NamedThings = named(),
    standing: PaletteStanding = .controlling
  ) -> [PaletteAction] {
    let actions = rows(query, named: named, standing: standing)
      .map(\.action)
    return actions.filter { if case .mac = $0 { true } else { false } }
  }

  private static func thing(_ kind: MacThing.Kind, _ number: UInt32) -> PaletteAction {
    .mac(MacThing(kind: kind, ask: 1, number: number))
  }

  // What stands under the Mac's name with nothing typed.
  private static func lately(_ state: PaletteState) -> [PaletteAction]? {
    let section = state.sections.first { $0.title == PaletteWords.on("Studio") }
    return section?.rows.map(\.action)
  }

  @Test("what the Mac names is listed only while it is controlled, and with nothing typed none of a Mac naming nothing")
  func onlyControlled() {
    #expect(!Self.macs("").isEmpty)
    #expect(!Self.macs("safari").isEmpty)
    for standing in [PaletteStanding.watching, .locked, .reconnecting, .needsAccessibility] {
      #expect(Self.macs("", standing: standing).isEmpty)
      #expect(Self.macs("safari", standing: standing).isEmpty)
    }
    #expect(Self.lately(Self.state("", named: NamedThings(), apps: ["Safari"])) == nil)
  }

  @Test("with nothing typed the windows behind the one in front are listed, three at most, front to back")
  func windowsFirst() {
    let numbers: ClosedRange<UInt32> = 1...9
    let many = Self.named(windows: numbers.map { .sample(id: $0, app: "Terminal", title: "zsh") })
    let window = { Self.thing(.window(display: 1), $0) }
    #expect(Self.lately(Self.state("", named: many)) == [window(2), window(3), window(4)])
    // The one in front is on another display than the one shown, so it isn't seen.
    #expect(Self.lately(Self.state("", named: many, shown: 2)) == [window(1), window(2), window(3)])
  }

  @Test("with nothing typed an app opened lately is listed after the windows, unless it has one or is gone")
  func appsNext() {
    let named = Self.named(apps: ["Calendar", "Mail", "Notes", "Safari"])
    let state = Self.state("", named: named, apps: ["Notes", "Mail", "Gone", "Calendar"])
    #expect(
      Self.lately(state) == [Self.thing(.window(display: 2), 42), Self.thing(.app, 1), Self.thing(.app, 0)]
    )
  }

  @Test("the Mac's windows stand under Recent, so Return on a palette just opened runs the action run last")
  func underRecent() {
    let state = Self.state("", recents: [.toggleStats])
    let titles = state.sections.map(\.title)
    #expect(titles.prefix(2) == [PaletteWords.recent, PaletteWords.on("Studio")])
    #expect(state.chosen == .toggleStats)
  }

  @Test("a window is found by its title or its app, an app by its name and a command by its own, never by its menu")
  func found() {
    #expect(Self.macs("safari") == [Self.thing(.window(display: 1), 41), Self.thing(.app, 1)])
    #expect(Self.macs("packing") == [Self.thing(.window(display: 2), 42)])
    let export = Self.rows("pdf")
    #expect(export.map(\.action) == [Self.thing(.command, 1)])
    #expect(export.first?.detail == "File › Export To" && export.first?.keys == nil)
    #expect(Self.macs("export").isEmpty)
  }

  @Test("in a rank the Mac's windows, apps and commands stand before Echo's own, and a better rank before them all")
  func order() {
    let windows = [MacWindow.sample(id: 9, app: "Mail", title: "Resend")]
    let rows = Self.rows("send", named: Self.named(windows: windows, apps: ["Send Anywhere"]))
    #expect(
      rows.map(\.action) == [Self.thing(.app, 0), .sendFiles, .sendPhotos, Self.thing(.window(display: 1), 9)]
    )
    #expect(Self.rows("c").first?.action == Self.thing(.command, 0))
  }

  @Test("in a rank what was opened or run lately leads, the Mac's before Echo's own, an app's windows with it")
  func latelyFirst() {
    let apps = ["Notes", "Safari", "Slack", "Stocks"]
    let rows = Self.rows("s", named: Self.named(apps: apps), recents: [.sendPhotos], apps: ["Stocks", "Safari"])
    let actions = rows.map(\.action)
    #expect(
      actions.prefix(6) == [
        Self.thing(.window(display: 1), 41), Self.thing(.app, 3), Self.thing(.app, 1), .sendPhotos,
        Self.thing(.app, 2), .sendFiles,
      ]
    )
  }

  @Test("a Mac with many windows of one name lists its first eight, so the rest of the list stays in sight")
  func most() {
    let numbers: ClosedRange<UInt32> = 1...20
    let many = numbers.map { MacWindow.sample(id: $0, app: "Terminal", title: "zsh") }
    let first = numbers.prefix(8)
      .map { Self.thing(.window(display: 1), $0) }
    #expect(Self.macs("zsh", named: Self.named(windows: many)) == first)
  }

  @Test("the field says it searches the Mac too only where that Mac is controlled and said what it can open")
  func prompt() {
    #expect(Self.state("").prompt == PaletteWords.prompt(with: "Studio"))
    #expect(Self.state("", named: NamedThings()).prompt == PaletteWords.prompt)
    #expect(Self.state("", standing: .watching).prompt == PaletteWords.prompt)
  }

  @Test("Last Window is listed while a Mac that names its windows is controlled, and by no other")
  func lastWindow() {
    let lists = { (named: NamedThings, standing: PaletteStanding) in
      Self.rows("", named: named, standing: standing)
        .contains { $0.action == .lastWindow && $0.runs }
    }
    #expect(lists(Self.named(), .controlling))
    #expect(!lists(Self.named(), .watching))
    #expect(!lists(NamedThings(), .controlling))
  }
}
