import SwiftUI

/// The icon of a window's app on its tile, its place kept until it comes.
struct WindowTileIcon: View {
  /// The icon; nil until it comes, and where there is none.
  let icon: CGImage?
  /// How large it is.
  let side: CGFloat
  @Environment(\.displayScale) private var scale

  var body: some View {
    ZStack {
      if let icon {
        Image(decorative: icon, scale: scale)
          .resizable()
          .interpolation(.high)
          .transition(.opacity)
      }
    }
    .frame(width: side, height: side)
    .animation(Motion.strong(Motion.crossFade), value: icon == nil)
  }
}

#if DEBUG
  #Preview("An app's icon") {
    WindowTileIcon(
      icon: PreviewStates.appIcon(for: MacThing(kind: .app, ask: 1, number: 1)),
      side: WindowCardLayout.nameIcon
    )
    .padding()
  }
#endif
