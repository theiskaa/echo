import SwiftUI

/// A key in Customize Keys that a tap opens the menu of, by it, as the system's own menu looks. Not that menu: held,
/// the key is only ever dragged, and a `contextMenu` or a `Menu` on it took the finger of one held a second and a half,
/// and then chose what it slid over, Remove too.
struct KeyMenu<Tile: View, Choices: View>: View {
  /// The key's tile.
  @ViewBuilder let tile: Tile
  /// The menu's buttons, any of which closes it.
  @ViewBuilder let choices: Choices
  @State private var isOpen = false

  var body: some View {
    Button {
      isOpen = true
    } label: {
      tile
    }
    .buttonStyle(.plain)
    .popover(isPresented: $isOpen) {
      ViewThatFits(in: .vertical) {
        list
        ScrollView { list }
      }
      .presentationCompactAdaptation(.popover)
    }
  }

  private var list: some View {
    VStack(spacing: .zero) {
      choices
    }
    .buttonStyle(KeyMenuChoice())
    .padding(.vertical, KeyRowLayout.editorMenuEdge)
  }
}

#if DEBUG
  #Preview("Tap it, light and dark") {
    LightAndDark {
      KeyMenu {
        KeyTile(cap: PreviewStates.keyRowCap(.shift))
      } choices: {
        Button("Move to Left") {}
        Button("Remove", role: .destructive) {}
      }
      .padding()
      .background(Colors.listCard)
    }
  }
#endif
