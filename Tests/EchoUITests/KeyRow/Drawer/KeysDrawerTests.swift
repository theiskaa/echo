#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct KeysDrawerTests {
    @Test("a finger on ⌘ that slides at once finds each command where it will stand, while the card still slides out")
    func restingPlaces() throws {
      var open = PreviewStates.keyRow
      open.panel = PreviewStates.commandPanel
      let standing = try #require(told(by: [open]).last)
      var windows = PreviewStates.keyRow
      windows.windows = PreviewStates.windowCard
      #expect(!standing.isEmpty)
      for before in [PreviewStates.keyRow, windows] {
        let sliding = told(by: [before, open])
        #expect(sliding.allSatisfy { $0.isEmpty || $0 == standing })
        #expect(sliding.contains(standing))
      }
    }

    // Where the commands were told to stand as the row took each state in turn.
    private func told(by states: [KeyRowState]) -> [[MacCommand: CGRect]] {
      let places = Places()
      let rows = states.map { state in
        KeyRow(state: state) { event in
          if case .commandsLaidOut(let tiles) = event {
            places.told.append(tiles)
          }
        }
        .padding(.top, 500)
      }
      _ = UnseenWindow.drawings(rows, size: CGSize(width: 386, height: 600))
      return places.told
    }

    private final class Places {
      var told: [[MacCommand: CGRect]] = []
    }
  }
#endif
