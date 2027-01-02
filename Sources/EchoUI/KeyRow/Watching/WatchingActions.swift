import SwiftUI

/// Actions while the person watches a Mac they may control, standing where it does among the keys (``WatchingBar``,
/// ``RailTools``): a round button that opens the command palette, drawn as its key is, with no glass of its own.
struct WatchingActions: View {
  /// "Actions".
  let name: String
  /// How wide it is.
  let side: CGFloat
  /// How large its symbol is drawn, as its key's is there.
  let scale: CGFloat
  let open: () -> Void

  var body: some View {
    Button(action: open) {
      KeyRowGlyph(face: .symbol(KeyRowSymbols.palette))
        .environment(\.keyFaceScale, scale)
        .frame(width: side, height: side)
        .contentShape(Circle())
        .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .named(name)
    .accessibilityShowsLargeContentViewer {
      Label(name, systemImage: KeyRowSymbols.palette)
    }
  }
}

#if DEBUG
  #Preview("On glass, light and dark") {
    LightAndDark {
      WatchingActions(
        name: PreviewStates.watchingBar.actions,
        side: RailLayout.width(key: KeyRowLayout.key),
        scale: 1
      ) {}
      .glassCard(radius: RailLayout.width(key: KeyRowLayout.key) / 2)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
