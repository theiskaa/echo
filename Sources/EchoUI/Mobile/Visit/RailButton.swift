import SwiftUI

/// A round button on glass, as wide as a rail: the way back beside a sideways picture (``StageRail``), and the way out
/// of full screen (``FullScreenSides``).
struct RailButton: View {
  let name: String
  let symbol: String
  /// How wide the rail is.
  let width: CGFloat
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: symbol)
        .barGlyph()
        .frame(width: width, height: width)
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .background { FullScreenGround() }
    .glassEffect(.regular.interactive(), in: .circle)
    .named(name)
    .accessibilityShowsLargeContentViewer()
    .dynamicTypeSize(...RailLayout.largestText)
  }
}

#if DEBUG
  #Preview("Back, light and dark") {
    LightAndDark {
      RailButton(
        name: "Back",
        symbol: "chevron.backward",
        width: RailLayout.width(key: KeyRowLayout.key)
      ) {}
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
