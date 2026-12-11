import SwiftUI

/// The bar's View menu of the window's own items, standing after a visit's controls where no menu bar holds them,
/// named and drawn as the menu the controls fold into one column wide.
struct ViewMenu: View {
  /// The symbol of the View menu, on its own or with the controls folded into it.
  static let symbol = "ellipsis"

  /// "View".
  let title: String
  let items: WindowItemsState
  let send: (MobileEvent) -> Void

  var body: some View {
    Menu {
      ViewMenuItems(state: items, send: send)
    } label: {
      Label(title, systemImage: Self.symbol)
    }
    .accessibilityLabel(title)
  }
}
