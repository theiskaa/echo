import EchoModel
import Testing

@testable import EchoFront

struct PalettePresenterTests {
  private static let shortcut = ControlShortcut(keyCode: KeyCode.slash, character: "/", modifiers: .command)
  private static let items = WindowItemsState(
    keysMenu: "Keys",
    keys: "Hide Keys",
    customize: "Customize Keys…",
    palette: "Actions"
  )
  private static let needsControl: [PaletteAction] = [.sendFiles, .sendPhotos, .bringCopied, .toggleControl]

  @Test("with no visit only Send Files… and Send Photos… are listed under Files, greyed with the way to open a Mac")
  func noVisit() {
    let state = PalettePresenter.state(Self.facts(nil))
    #expect(state.sections.map(\.title) == [PaletteWords.files, PaletteWords.echo])
    #expect(Self.reason(.sendFiles, state) == PaletteWords.openToSendFiles)
    #expect(Self.reason(.sendPhotos, state) == PaletteWords.openToSendPhotos)
    #expect(Self.row(.bringCopied, state) == nil)
    #expect(Self.row(.openAnotherMac, state) == nil)
    #expect(state.chosen == .gestures)
  }

  @Test("while controlling every row runs and the empty query shows Files, This visit and Echo")
  func controlling() {
    let state = PalettePresenter.state(Self.facts(Self.visit(.controlling)))
    #expect(state.sections.map(\.title) == [PaletteWords.files, PaletteWords.visit, PaletteWords.echo])
    #expect(state.rows.allSatisfy { $0.runs })
    #expect(state.chosen == .sendFiles)
    #expect(Self.row(.bringCopied, state)?.title == PaletteWords.bring("Studio"))
  }

  @Test(
    "while watching Send Files…, Send Photos… and Bring run, as Echo takes control for them, and so does Take Control"
  )
  func watching() {
    let state = PalettePresenter.state(Self.facts(Self.visit(.watching)))
    for action in Self.needsControl {
      #expect(Self.row(action, state)?.runs == true)
    }
    #expect(Self.section(PaletteWords.files, state)?.reason == nil)
    #expect(state.chosen == .sendFiles)
  }

  @Test("while locked, watch only or without Accessibility only the rows that need control are greyed, with why")
  func heldBack() {
    let cases: [(PaletteStanding, String)] = [
      (.locked, ViewerWords.locked("Studio")),
      (.watchOnly, PaletteWords.watchOnly("Studio")),
      (.needsAccessibility, PaletteWords.needsAccessibility("Studio")),
    ]
    for (standing, why) in cases {
      let state = PalettePresenter.state(Self.facts(Self.visit(standing)))
      for action in Self.needsControl {
        #expect(Self.reason(action, state) == why)
      }
      #expect(Self.row(.toggleStats, state)?.runs == true)
      #expect(Self.row(.disconnect, state)?.runs == true)
    }
  }

  @Test("while reconnecting the rows that need control wait for it and the picture's rows still run")
  func reconnecting() {
    let state = PalettePresenter.state(Self.facts(Self.visit(.reconnecting)))
    for action in Self.needsControl {
      #expect(Self.reason(action, state) == PaletteWords.reconnects("Studio"))
    }
    #expect(Self.row(.actualSize, state)?.runs == true)
    #expect(Self.row(.toggleSound, state)?.runs == true)
  }

  @Test("before the Mac lets this device in every visit row waits for it")
  func opening() {
    let state = PalettePresenter.state(Self.facts(Self.visit(.opening)))
    #expect(Self.reason(.sendFiles, state) == PaletteWords.lettingIn("Studio"))
    #expect(Self.reason(.actualSize, state) == PaletteWords.lettingIn("Studio"))
    #expect(Self.reason(.toggleControl, state) == PaletteWords.lettingIn("Studio"))
  }

  @Test("let in with no picture yet, every visit row says it waits for the picture")
  func noPicture() {
    let state = PalettePresenter.state(Self.facts(Self.visit(.noPicture)))
    for action in [PaletteAction.sendFiles, .actualSize, .toggleControl] {
      #expect(Self.reason(action, state) == "Waiting for the picture")
    }
  }

  @Test("a greyed row stays in its place rather than hiding or moving")
  func greyedRowsKeepTheirPlace() {
    let controlling = PalettePresenter.state(Self.facts(Self.visit(.controlling)))
    let locked = PalettePresenter.state(Self.facts(Self.visit(.locked)))
    #expect(controlling.rows.map(\.action) == locked.rows.map(\.action))
  }

  @Test("a Show row names its display by its id, so the row lit stays on that display as the Mac's list reorders")
  func showRowsByID() {
    var visit = Self.visit(.controlling)
    let builtIn = DisplayChoice(id: 1, name: "Built-in")
    let studio = DisplayChoice(id: 4, name: "Studio Display")
    let other = DisplayChoice(id: 7, name: "LG")
    visit.displays = [builtIn, studio, other]
    visit.shownDisplay = 1
    var facts = Self.facts(visit)
    facts.typing = true
    facts.chosen = .showDisplay(4)
    #expect(Self.row(.showDisplay(4), PalettePresenter.state(facts))?.title == PaletteWords.show("Studio Display"))
    visit.displays = [builtIn, other, studio]
    facts.visit = visit
    let state = PalettePresenter.state(facts)
    #expect(state.lit == .showDisplay(4))
    #expect(Self.row(.showDisplay(4), state)?.title == PaletteWords.show("Studio Display"))
    #expect(Self.row(.showDisplay(1), state) == nil)
  }

  @Test("a query drops the headers and lists every matching row, best first, the first that runs chosen")
  func searching() {
    var facts = Self.facts(Self.visit(.watching))
    facts.query = "s"
    let state = PalettePresenter.state(facts)
    #expect(state.sections.count == 1)
    #expect(state.sections.first?.title == nil)
    #expect(state.rows.first?.action == .sendFiles)
    #expect(state.chosen == state.rows.first(where: \.runs)?.action)
    #expect(state.empty == nil)
  }

  @Test("a query nothing matches lists no rows and says so with what was typed")
  func noMatch() {
    var facts = Self.facts(Self.visit(.controlling))
    facts.query = " xyz "
    let state = PalettePresenter.state(facts)
    #expect(state.sections.isEmpty)
    #expect(state.chosen == nil)
    #expect(state.empty == PaletteWords.noMatch("xyz"))
  }

  @Test("the keys show beside a row only while Echo's items show their keys")
  func keys() {
    var facts = Self.facts(Self.visit(.controlling))
    #expect(Self.row(.settings, PalettePresenter.state(facts))?.keys == MenuKeys.settings.shown)
    #expect(Self.row(.toggleControl, PalettePresenter.state(facts))?.keys == Self.shortcut.shown)
    facts.showsKeys = false
    #expect(Self.row(.settings, PalettePresenter.state(facts))?.keys == nil)
  }

  @Test("the keyboard's hints show only while a hardware keyboard is attached")
  func hints() {
    var facts = Self.facts(Self.visit(.controlling))
    #expect(PalettePresenter.state(facts).hints.isEmpty)
    facts.hardwareKeyboard = true
    #expect(PalettePresenter.state(facts).hints == PaletteWords.hints)
  }

  @Test("without a hardware keyboard the on-screen keyboard comes up with the palette, and with one none does")
  func softKeyboard() {
    var facts = Self.facts(Self.visit(.controlling))
    #expect(PalettePresenter.state(facts).softKeyboard)
    facts.hardwareKeyboard = true
    #expect(!PalettePresenter.state(facts).softKeyboard)
  }

  @Test("a chosen row stays chosen while it shows and runs, else the first that runs is")
  func chosenKept() {
    var facts = Self.facts(Self.visit(.controlling))
    facts.chosen = .toggleStats
    #expect(PalettePresenter.state(facts).chosen == .toggleStats)
    facts.query = "send"
    #expect(PalettePresenter.state(facts).chosen == .sendFiles)
  }

  @Test("a step moves over the rows that run only, stopping at either end")
  func steps() {
    let state = PalettePresenter.state(Self.facts(Self.visit(.watching)))
    let runs = state.rows
      .filter(\.runs)
      .map(\.action)
    #expect(PalettePresenter.chosen(after: state, step: -1) == runs.first)
    #expect(PalettePresenter.chosen(after: state, step: 1) == runs[1])
    var last = state
    last.chosen = runs.last
    #expect(PalettePresenter.chosen(after: last, step: 1) == runs.last)
  }

  @Test("with nothing typed the actions run lately that run now come first under Recent, each shown once, and lit")
  func recents() {
    var facts = Self.facts(Self.visit(.controlling))
    facts.recents = [.toggleStats, .sendFiles, .settings]
    let state = PalettePresenter.state(facts)
    #expect(state.sections.first?.title == PaletteWords.recent)
    #expect(state.sections.first?.rows.map(\.action) == [.toggleStats, .sendFiles, .settings])
    #expect(state.rows.filter { $0.action == .sendFiles }.count == 1)
    #expect(state.chosen == .toggleStats)
  }

  @Test("an action run lately that can't run now stays in its section rather than under Recent")
  func recentsThatCantRun() {
    var facts = Self.facts(Self.visit(.locked))
    facts.recents = [.sendFiles, .gestures]
    let state = PalettePresenter.state(facts)
    #expect(state.sections.first?.rows.map(\.action) == [.gestures])
    #expect(state.sections.first { $0.title == PaletteWords.files }?.rows.first?.action == .sendFiles)
  }

  @Test("while typing there is no Recent: the rows that match, in the order they match")
  func recentsWhileTyping() {
    var facts = Self.facts(Self.visit(.controlling))
    facts.recents = [.settings]
    facts.query = "send"
    let state = PalettePresenter.state(facts)
    #expect(state.sections.map(\.title) == [nil])
    #expect(state.rows.first?.action == .sendFiles)
  }

  @Test("a section none of whose rows can run says why once, in its own words where their reasons differ")
  func sectionReasons() {
    let home = PalettePresenter.state(Self.facts(nil))
    #expect(Self.section(PaletteWords.files, home)?.reason == PaletteWords.openToUseFiles)
    let back = PalettePresenter.state(Self.facts(Self.visit(.reconnecting)))
    #expect(Self.section(PaletteWords.files, back)?.reason == PaletteWords.reconnects("Studio"))
    #expect(Self.section(PaletteWords.visit, back)?.reason == nil)
    let controlling = PalettePresenter.state(Self.facts(Self.visit(.controlling)))
    #expect(controlling.sections.allSatisfy { $0.reason == nil })
  }

  @Test("a row found by what was typed marks the letters that matched, a word's start before anywhere")
  func matchedLetters() {
    var facts = Self.facts(Self.visit(.controlling))
    facts.query = "stat"
    #expect(Self.row(.toggleStats, PalettePresenter.state(facts))?.matched == 5..<9)
    facts.query = ""
    let rows = PalettePresenter.state(facts).rows
    #expect(rows.allSatisfy { $0.matched == nil })
  }

  @Test("the list keeps the lit row in sight, and its top while it opened by touch with nothing lit")
  func scrollTarget() {
    var facts = Self.facts(Self.visit(.controlling))
    facts.chosen = .settings
    #expect(PalettePresenter.state(facts).scrollTarget == nil)
    facts.typing = true
    #expect(PalettePresenter.state(facts).scrollTarget == .settings)
    let moved = PalettePresenter.chosen(after: PalettePresenter.state(facts), step: -1)
    facts.chosen = moved
    #expect(PalettePresenter.state(facts).scrollTarget == moved)
  }

  @Test("on a Mac only what its menus and window do are listed, with their keys: no Files, Gestures or other Mac")
  func mac() {
    var visit = Self.visit(.watching)
    visit.displays = [DisplayChoice(id: 1, name: "Built-in"), DisplayChoice(id: 2, name: "LG")]
    visit.shownDisplay = 1
    var facts = PaletteFacts(here: .mac, visit: visit, items: nil, shortcut: Self.shortcut, showsKeys: true)
    facts.recents = [.sendFiles, .gestures, .toggleStats]
    let state = PalettePresenter.state(facts)
    #expect(state.sections.map(\.title) == [PaletteWords.recent, PaletteWords.visit, PaletteWords.echo])
    let listed: [PaletteAction] = [
      .toggleStats, .toggleControl, .showDisplay(2), .actualSize, .toggleSound, .disconnect, .settings, .addMac,
    ]
    #expect(state.rows.map(\.action) == listed)
    #expect(Self.row(.toggleControl, state)?.keys == Self.shortcut.shown)
    #expect(Self.row(.toggleStats, state)?.keys == MenuKeys.stats.shown)
    #expect(Self.row(.settings, state)?.keys == MenuKeys.settings.shown)
    facts.visit = nil
    let home = PalettePresenter.state(facts)
    #expect(home.rows.map(\.action) == [.settings, .addMac, .lookAgain])
  }

  @Test("Files, Gestures and the way to another Mac are listed on an iPad and an iPhone, never on a Mac")
  func eachDevice() {
    let held: [PaletteAction] = [.sendFiles, .gestures, .openAnotherMac]
    let listed = [Here.mac, .iPad, .iPhone].map { here in
      var facts = Self.facts(Self.visit(.controlling))
      facts.here = here
      let rows = PalettePresenter.state(facts).rows
      return held.filter { action in rows.contains { $0.action == action } }
    }
    #expect(listed == [[], held, held])
  }

  @Test("Add a Device… is listed everywhere with ⌘N, and Look Again only with no Mac open, greyed while a look runs")
  func addingAndLooking() {
    for here in [Here.mac, .iPad, .iPhone] {
      var facts = Self.facts(Self.visit(.controlling))
      facts.here = here
      let open = PalettePresenter.state(facts)
      #expect(Self.row(.addMac, open)?.keys == MenuKeys.addMac.shown)
      #expect(Self.row(.lookAgain, open) == nil)
      facts.visit = nil
      #expect(Self.row(.lookAgain, PalettePresenter.state(facts))?.runs == true)
      facts.looking = true
      #expect(Self.reason(.lookAgain, PalettePresenter.state(facts)) == MacWords.lookingAgain)
    }
  }

  @Test("the way to add a Mac wears the link of the sidebar's row on a Mac, and the home button's sign elsewhere")
  func addingWears() {
    let worn = [Here.mac, .iPad, .iPhone].map { here in
      var facts = Self.facts(nil)
      facts.here = here
      return Self.row(.addMac, PalettePresenter.state(facts))?.symbol
    }
    #expect(worn == ["link", "qrcode.viewfinder", "qrcode.viewfinder"])
  }

  @Test("where this device's key can't be read, only a Mac lists the way to add one, and none looks again")
  func keyUnread() {
    let adds = [Here.mac, .iPad, .iPhone].map { here in
      var facts = Self.facts(nil)
      facts.here = here
      facts.looking = nil
      let state = PalettePresenter.state(facts)
      #expect(Self.row(.lookAgain, state) == nil)
      return Self.row(.addMac, state) != nil
    }
    #expect(adds == [true, false, false])
  }

  @Test("on a palette just opened with Disconnect the first row that runs, Return lights the next, unless searched for")
  func disconnectNeverLitFirst() {
    var visit = Self.visit(.opening)
    visit.viewer.soundTitle = nil
    var facts = PaletteFacts(here: .mac, visit: visit, items: nil, shortcut: Self.shortcut, showsKeys: true)
    #expect(PalettePresenter.state(facts).chosen == .settings)
    facts.query = "disc"
    #expect(PalettePresenter.state(facts).chosen == .disconnect)
  }

  @Test("Talk to Type is listed only where the person may talk")
  func talk() {
    var facts = Self.facts(Self.visit(.controlling))
    #expect(Self.row(.talk, PalettePresenter.state(facts)) == nil)
    facts.talks = true
    #expect(Self.row(.talk, PalettePresenter.state(facts))?.runs == true)
  }

  private static func facts(_ visit: PaletteVisit?) -> PaletteFacts {
    PaletteFacts(here: .iPad, visit: visit, items: visit == nil ? nil : items, shortcut: shortcut, showsKeys: true)
  }

  private static func visit(_ standing: PaletteStanding) -> PaletteVisit {
    var viewer = ViewerMenuState(
      connected: true,
      canControl: standing != .watchOnly,
      controlling: standing == .controlling,
      showsStats: false,
      scale: .fit,
      scales: true,
      sends: standing == .controlling
    )
    viewer.soundTitle = "Hear Studio"
    viewer.soundHears = false
    return PaletteVisit(name: "Studio", standing: standing, viewer: viewer, leave: "Disconnect")
  }

  private static func row(_ action: PaletteAction, _ state: PaletteState) -> PaletteRow? {
    state.rows.first { $0.action == action }
  }

  private static func section(_ title: String, _ state: PaletteState) -> PaletteSection? {
    state.sections.first { $0.title == title }
  }

  private static func reason(_ action: PaletteAction, _ state: PaletteState) -> String? {
    row(action, state)?.reason
  }
}
