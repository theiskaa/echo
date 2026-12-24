import EchoModel
import Testing

@testable import EchoFront

struct PaletteRecentsTests {
  @Test("an action run goes first, once, and the list keeps the three latest")
  func noting() {
    var recents: [PaletteAction] = []
    for action: PaletteAction in [.settings, .fit, .toggleStats, .fit, .gestures] {
      recents = PaletteRecents.noting(action, in: recents)
    }
    #expect(recents == [.gestures, .fit, .toggleStats])
  }

  @Test("a display's row and Disconnect are never kept, so Return on a palette just opened never ends a visit")
  func neverKept() {
    let recents: [PaletteAction] = [.settings]
    #expect(PaletteRecents.noting(.disconnect, in: recents) == recents)
    #expect(PaletteRecents.noting(.showDisplay(4), in: recents) == recents)
  }

  @Test("Look Again is never kept, so no row moves as a look ends and Return runs the one that was lit")
  func lookAgainNeverKept() {
    let recents: [PaletteAction] = [.settings]
    #expect(PaletteRecents.noting(.lookAgain, in: recents) == recents)
    #expect(PaletteRecents.read(["lookAgain", "settings"]) == recents)
  }

  @Test("the list reads back as it was kept, words it doesn't know left out")
  func keptAndRead() {
    let recents: [PaletteAction] = [.toggleControl, .sendFiles, .customizeKeys]
    #expect(PaletteRecents.read(PaletteRecents.kept(recents)) == recents)
    #expect(PaletteRecents.read(["fit", "somethingNew", "gestures"]) == [.fit, .gestures])
  }
}
