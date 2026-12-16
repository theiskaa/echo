import EchoUI
import Testing

@testable import EchoMobile

struct PaletteSessionTests {
  @Test("Esc empties the field first, and closes the palette only once it is empty")
  func escapeClearsThenCloses() {
    var session = PaletteSession()
    session.toggle(typing: true, heard: 0)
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
    session.toggle(typing: false, heard: 0)
    session.run(PaletteRun(.sendFiles))
    session.run(PaletteRun(.sendFiles))
    session.run(PaletteRun(.settings))
    #expect(!session.isOpen)
    #expect(session.dismissed() == PaletteRun(.sendFiles))
    #expect(session.dismissed() == nil)
  }

  @Test("closing without running a row runs nothing as the palette leaves")
  func closingRunsNothing() {
    var session = PaletteSession()
    session.toggle(typing: false, heard: 0)
    session.close()
    #expect(session.dismissed() == nil)
  }

  @Test("the palette holds the picture's input from its open until it is gone, not only while it shows")
  func holdsUntilGone() {
    var session = PaletteSession()
    #expect(!session.holds)
    session.toggle(typing: true, heard: 0)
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
    session.toggle(typing: false, heard: 0)
    session.run(PaletteRun(.sendPhotos))
    session.toggle(typing: true, heard: 1)
    #expect(!session.isOpen)
    #expect(session.dismissed() == PaletteRun(.sendPhotos))
    session.toggle(typing: true, heard: 2)
    #expect(session.isOpen)
    #expect(session.heardAtOpen == 2)
  }

  @Test("told it finished leaving while it is open, as a card that becomes a sheet, it runs nothing and stays open")
  func dismissedWhileOpen() {
    var session = PaletteSession()
    session.toggle(typing: false, heard: 0)
    #expect(session.dismissed() == nil)
    #expect(session.isOpen)
  }

  @Test("opening again starts empty, with the copies heard so far, and toggling while open closes it")
  func toggles() {
    var session = PaletteSession()
    session.toggle(typing: true, heard: 3)
    session.type("fit")
    session.toggle(typing: true, heard: 4)
    #expect(!session.isOpen)
    _ = session.dismissed()
    session.toggle(typing: false, heard: 5)
    #expect(session.isOpen)
    #expect(session.query.isEmpty)
    #expect(!session.typing)
    #expect(session.heardAtOpen == 5)
  }

  @Test("a Show row runs on the display it aimed at wherever it stands once the palette is gone, and not once it went")
  func showRowFollowsItsDisplay() {
    let run = PaletteRun(.showDisplay(1), among: ["Built-in", "Studio Display", "LG"])
    #expect(run.action(among: ["Built-in", "Studio Display", "LG"]) == .showDisplay(1))
    #expect(run.action(among: ["Studio Display", "LG"]) == .showDisplay(0))
    #expect(run.action(among: ["Built-in", "LG"]) == nil)
    let fit = PaletteRun(.fit)
    #expect(fit.action(among: []) == .fit)
  }
}
