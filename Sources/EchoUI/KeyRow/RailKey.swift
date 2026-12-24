import SwiftUI

/// A cell of a rail's card with its key (``RailCell``): the person's key or the shortcut key More swaps into its
/// place, the one giving way to the other in the cell (``KeysSwapPage``), or nothing where the shorter page leaves it
/// empty. A key the same on both pages stays as they swap. It presses as on the row (``KeyRowFixedKey``).
struct RailKey: View {
  let cell: RailCell
  let state: KeyRowState
  /// A cell across, a key's height at the person's text size, and the line's height.
  let width: CGFloat
  let height: CGFloat
  /// Where its touch is told while its line scrolls; nil where it presses at once.
  var waiting: KeyRowWaiting?
  /// Whether a finger holds the arrows' joystick.
  let arrowsHeld: Bool
  let send: (KeyRowEvent) -> Void

  var body: some View {
    faces
      .frame(width: width, height: height)
  }

  // The key on the page that shows, a key the same on both drawn once.
  private var faces: some View {
    ZStack {
      if cell.mine == cell.shortcut {
        if let key = cell.mine {
          face(key)
        }
      } else {
        if let key = cell.mine {
          face(key)
            .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
        }
        if let key = cell.shortcut {
          face(key)
            .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
        }
      }
    }
  }

  private func face(_ key: KeyRowKey) -> some View {
    KeyRowFixedKey(
      state: state,
      key: key,
      width: width,
      height: height,
      full: width,
      waiting: waiting,
      arrowsHeld: arrowsHeld,
      send: send
    )
  }
}

#if DEBUG
  #Preview("A key on both pages, one that swaps, and an empty cell on the person's page, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([PreviewStates.keyRow, PreviewStates.keyRowSwapped], id: \.swapped) { row in
          VStack(spacing: .zero) {
            ForEach(
              RailKeys.cards(left: row.left, middle: row.middle, shortcuts: row.shortcuts, right: row.right).tools,
              id: \.mine
            ) { cell in
              RailKey(
                cell: cell,
                state: row,
                width: KeyRowLayout.key,
                height: KeyRowLayout.key,
                arrowsHeld: false
              ) { _ in }
            }
          }
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
