#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct CommandPaletteTests {
    @Test("where nothing typed matches, the list's place says so, though the list has no row to give it a width")
    func nothingMatches() {
      let room = CGSize(width: 600, height: 480)
      let palettes = [PreviewStates.paletteNoMatch.empty, ""].map { said in
        var state = PreviewStates.paletteNoMatch
        state.empty = said
        return CommandPalette(state: state, room: room) { _ in }
      }
      let drawn = UnseenWindow.drawings(palettes, size: room)
      #expect(drawn.count == 2)
      #expect(drawn.first != drawn.last)
    }
  }
#endif
