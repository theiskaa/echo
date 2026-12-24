import SwiftUI

/// A submenu's row: what it chooses beside its symbol, and the choice as it stands under it, as the system's own menus
/// say it.
struct MenuValueLabel: View {
  let title: String
  /// What is chosen now.
  let value: String
  let symbol: String

  var body: some View {
    Text(title)
    Text(value)
    Image(systemName: symbol)
  }
}

#if DEBUG
  #Preview("In a menu") {
    Menu(PreviewStates.controlling.controlsMenu) {
      Menu {
        Button("Studio Display") {}
      } label: {
        MenuValueLabel(title: "Display", value: "Studio Display", symbol: ControlsMenuItems.displaySymbol)
      }
    }
    .padding()
  }
#endif
