import EchoFront
import EchoModel
import Testing

struct PaletteSessionTests {
  @Test("Esc empties the field first, and closes the palette only once it is empty")
  func escapeClearsThenCloses() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.type("sen")
    session.escape()
    #expect(session.isOpen)
    #expect(session.query.isEmpty)
    session.escape()
    #expect(!session.isOpen)
  }

  @Test("a row runs only once the palette has gone, and a second tap or Return before then runs nothing more")
  func runsOnceAfterLeaving() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.run(Self.ran(.sendFiles))
    session.run(Self.ran(.sendFiles))
    session.run(Self.ran(.settings))
    #expect(!session.isOpen)
    #expect(session.dismissed() == Self.ran(.sendFiles))
    #expect(session.dismissed() == nil)
  }

  @Test("closing without running a row runs nothing as the palette leaves")
  func closingRunsNothing() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.close()
    #expect(session.dismissed() == nil)
  }

  @Test("the palette holds the picture's input from its open until it is gone, not only while it shows")
  func holdsUntilGone() {
    var session = PaletteSession()
    #expect(!session.holds)
    session.toggle(heard: 0)
    #expect(session.holds)
    session.escape()
    #expect(!session.isOpen)
    #expect(session.holds)
    _ = session.dismissed()
    #expect(!session.holds)
  }

  @Test("opening it again while it leaves does nothing, so the row run as it left still runs once it is gone")
  func reopeningWhileLeavingKeepsTheRow() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.run(Self.ran(.sendPhotos))
    session.toggle(heard: 1)
    #expect(!session.isOpen)
    #expect(session.dismissed() == Self.ran(.sendPhotos))
    session.toggle(heard: 2)
    #expect(session.isOpen)
    #expect(session.heardAtOpen == 2)
  }

  @Test("told it finished leaving while it is open, as a card that becomes a sheet, it runs nothing and stays open")
  func dismissedWhileOpen() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    #expect(session.dismissed() == nil)
    #expect(session.isOpen)
  }

  @Test("opening again starts empty, its field taking the keys, with the copies heard so far; toggling open closes it")
  func toggles() {
    var session = PaletteSession()
    session.toggle(heard: 3)
    session.type("fit")
    session.focus(false)
    session.toggle(heard: 4)
    #expect(!session.isOpen)
    _ = session.dismissed()
    session.toggle(heard: 5)
    #expect(session.isOpen)
    #expect(session.query.isEmpty)
    #expect(session.typing)
    #expect(session.heardAtOpen == 5)
  }

  @Test("a row run runs once the palette is gone only while a row of its action and its name then still runs")
  func runKeepsItsName() {
    let giveBack = PaletteRow(action: .toggleControl, title: "Give Back Control", symbol: "")
    let run = PaletteRun(giveBack)
    #expect(run.runs(among: [giveBack]))
    #expect(!run.runs(among: [PaletteRow(action: .toggleControl, title: "Take Control", symbol: "")]))
    let greyed = PaletteRow(action: .toggleControl, title: "Give Back Control", symbol: "", reason: "No")
    #expect(!run.runs(among: [greyed]))
    #expect(!run.runs(among: []))
  }

  @Test("Cancel run from the palette still leaves where it has turned into Disconnect meanwhile")
  func leavingRunsByAnyName() {
    let run = PaletteRun(PaletteRow(action: .disconnect, title: "Cancel", symbol: ""))
    let disconnect = PaletteRow(action: .disconnect, title: "Disconnect", symbol: "")
    #expect(run.runs(among: [disconnect]))
    #expect(!run.runs(among: []))
  }

  @Test("the run of a row is found by its action only where that row runs now")
  func runFoundWhereItRuns() {
    let giveBack = PaletteRow(action: .toggleControl, title: "Give Back Control", symbol: "")
    let greyed = PaletteRow(action: .settings, title: "Settings", symbol: "", reason: "No")
    #expect(PaletteRun(.toggleControl, among: [greyed, giveBack]) == PaletteRun(giveBack))
    #expect(PaletteRun(.settings, among: [greyed, giveBack]) == nil)
    #expect(PaletteRun(nil, among: [greyed, giveBack]) == nil)
  }

  @Test("closed before it ever came on screen, it is gone at once, with the row run, as no leaving will be told")
  func goneAtOnceUnshown() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.toggle(heard: 0)
    #expect(session.settled() == nil)
    #expect(!session.holds)
    session.toggle(heard: 0)
    session.run(Self.ran(.sendFiles))
    #expect(session.settled() == Self.ran(.sendFiles))
    #expect(!session.holds)
  }

  @Test("a row run as a card leaves and a sheet shows runs only once both have left")
  func waitsForEveryPresentation() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.appeared()
    session.appeared()
    session.run(Self.ran(.sendFiles))
    #expect(session.settled() == nil)
    #expect(session.dismissed() == nil)
    #expect(session.holds)
    #expect(session.dismissed() == Self.ran(.sendFiles))
    #expect(!session.holds)
  }

  @Test("a presentation that came after the palette was gone still counts once it opens again, until it leaves")
  func latePresentationCounts() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    session.close()
    _ = session.settled()
    session.appeared()
    session.toggle(heard: 0)
    session.appeared()
    #expect(session.dismissed() == nil)
    session.run(Self.ran(.fit))
    #expect(session.settled() == nil)
    #expect(session.dismissed() == Self.ran(.fit))
  }

  @Test("the row lit stays lit as one before it comes to run, as Look Again once a look ends, until more is typed")
  func litStays() {
    var session = PaletteSession()
    session.toggle(heard: 0)
    // The first row lit as it draws on a Mac: Look Again, greyed while a look runs, comes before Pair… for this letter.
    func draw(looking: Bool) -> PaletteAction? {
      let facts = PaletteFacts(
        here: .mac,
        visit: nil,
        items: nil,
        looking: looking,
        shortcut: ControlShortcut(keyCode: KeyCode.slash, character: "/", modifiers: .command),
        showsKeys: true,
        query: session.query,
        chosen: session.chosen
      )
      let chosen = PalettePresenter.state(facts).chosen
      session.drew(lit: chosen)
      return chosen
    }
    session.type("a")
    #expect(draw(looking: true) == .addMac)
    #expect(draw(looking: false) == .addMac)
    session.escape()
    session.type("a")
    #expect(draw(looking: false) == .lookAgain)
  }

  // The run of a row with `action`.
  private static func ran(_ action: PaletteAction) -> PaletteRun {
    PaletteRun(PaletteRow(action: action, title: "", symbol: ""))
  }
}
