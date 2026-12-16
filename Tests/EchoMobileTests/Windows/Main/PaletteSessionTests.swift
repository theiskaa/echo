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
    session.run(.sendFiles)
    session.run(.sendFiles)
    session.run(.settings)
    #expect(!session.isOpen)
    #expect(session.dismissed() == .sendFiles)
    #expect(session.dismissed() == nil)
  }

  @Test("closing without running a row runs nothing as the palette leaves")
  func closingRunsNothing() {
    var session = PaletteSession()
    session.toggle(typing: false, heard: 0)
    session.close()
    #expect(session.dismissed() == nil)
  }

  @Test("opening again starts empty, with the copies heard so far, and toggling while open closes it")
  func toggles() {
    var session = PaletteSession()
    session.toggle(typing: true, heard: 3)
    session.type("fit")
    session.toggle(typing: true, heard: 4)
    #expect(!session.isOpen)
    session.toggle(typing: false, heard: 5)
    #expect(session.isOpen)
    #expect(session.query.isEmpty)
    #expect(!session.typing)
    #expect(session.heardAtOpen == 5)
  }
}
