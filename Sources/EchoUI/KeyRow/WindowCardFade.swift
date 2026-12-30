import SwiftUI

/// A part of the card of the Mac's windows that stays in its place and fades, as its windows fly to their tiles and
/// back (``WindowFlight``): the card's face, its title and its displays at once; a window's name and ring, which its
/// window in the picture has none of, only while the tiles are apart.
struct WindowCardFade: ViewModifier {
  /// Whether it shows only while the tiles are apart.
  var apart = false
  @Environment(\.windowCardStands) private var stands

  func body(content: Content) -> some View {
    content
      .animation(motion) {
        $0.opacity(stands ? 1 : 0)
      }
  }

  private var motion: Animation {
    guard apart else {
      return Motion.windowCard
    }
    return stands ? Motion.windowNames : Motion.windowLifts
  }
}

#if DEBUG
  #Preview("Tap: a name coming and going") {
    @Previewable @State var stands = true
    Text(PreviewStates.windowCard.title)
      .modifier(WindowCardFade(apart: true))
      .environment(\.windowCardStands, stands)
      .padding()
      .contentShape(Rectangle())
      .onTapGesture { stands.toggle() }
  }
#endif
