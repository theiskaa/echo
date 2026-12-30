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
    standing: PaletteStanding = .controlling
  ) -> [PaletteRow] {
    state(query, named: named, standing: standing).rows
  }

  private static func state(
    _ query: String,
    named: NamedThings = named(),
    standing: PaletteStanding = .controlling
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
    let visit = PaletteVisit(name: "Studio", standing: standing, viewer: viewer, leave: "Disconnect", named: named)
    let shortcut = ControlShortcut(keyCode: KeyCode.slash, character: "/", modifiers: .command)
    let facts = PaletteFacts(here: .iPhone, visit: visit, items: nil, shortcut: shortcut, showsKeys: true, query: query)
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

  @Test("what the Mac names is listed only once something is typed, and only while it is controlled")
  func onlyTyped() {
    #expect(Self.macs("").isEmpty)
    #expect(!Self.macs("safari").isEmpty)
    for standing in [PaletteStanding.watching, .locked, .reconnecting, .needsAccessibility] {
      #expect(Self.macs("safari", standing: standing).isEmpty)
    }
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

  @Test("in a rank Echo's own actions stand first, then windows, apps and commands, and a better rank before them all")
  func order() {
    let windows = [MacWindow.sample(id: 9, app: "Mail", title: "Resend")]
    let rows = Self.rows("send", named: Self.named(windows: windows, apps: ["Send Anywhere"]))
    #expect(
      rows.map(\.action) == [.sendFiles, .sendPhotos, Self.thing(.app, 0), Self.thing(.window(display: 1), 9)]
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
}
