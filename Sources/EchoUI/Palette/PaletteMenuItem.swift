import SwiftUI

/// Actions, first in a menu of the visit's controls, apart from them: opens the command palette, by touch, so its list
/// shows whole with no keyboard over it.
struct PaletteMenuItem: View {
  /// "Actions"; nil for nothing.
  let title: String?
  let open: () -> Void

  var body: some View {
    if let title {
      Button(title, systemImage: KeyRowSymbols.palette, action: open)
      Divider()
    }
  }
}

#if DEBUG
  #Preview("First in a menu") {
    Menu("View") {
      PaletteMenuItem(title: PreviewStates.palette.title) {}
      Button("Show Stats") {}
    }
    .padding()
  }
#endif
