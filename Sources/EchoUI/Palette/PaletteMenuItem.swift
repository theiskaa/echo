import SwiftUI

/// Actions, first in a menu of the visit's controls, apart from them: opens the command palette, by touch, so its list
/// shows whole with no keyboard over it.
struct PaletteMenuItem: View {
  /// "Actions"; nil for nothing.
  let title: String?
  let send: (MobileEvent) -> Void

  var body: some View {
    if let title {
      Button(title, systemImage: KeyRowSymbols.palette) { send(.openPalette(typing: false)) }
      Divider()
    }
  }
}

#if DEBUG
  #Preview("First in a menu") {
    Menu("View") {
      PaletteMenuItem(title: PreviewStates.palette.title) { _ in }
      Button("Show Stats") {}
    }
    .padding()
  }
#endif
