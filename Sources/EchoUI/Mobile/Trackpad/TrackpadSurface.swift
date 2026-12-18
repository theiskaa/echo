import SwiftUI

/// The trackpad under the picture: one made surface as wide as the picture and with its corner, flush with it, its
/// face as its look makes it (``PadLook``) and nothing printed on it. It is the trackpad while the person controls in
/// Trackpad mode, and what the watching card stands on before. A tap to click dips it for a moment, as a trackpad gives
/// under a press; with Reduce Motion it only dims for that moment. While it is the trackpad its corner is engraved in
/// its face (``PadPlacesView``).
struct TrackpadSurface: View {
  /// Counts the taps that clicked on it: each new one dips it.
  let presses: Int
  /// Its corner; nil while it shows none, as under the watching card.
  var places: PadPlacesState?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.padLook) private var look

  var body: some View {
    face
      .overlay {
        if let places {
          PadPlacesView(state: places)
            .clipShape(PadFaceLayout.shape)
            .padding(inset)
            .transition(.opacity)
        }
      }
      .keyframeAnimator(initialValue: CGFloat(1), trigger: presses) { [fades = reduceMotion] surface, depth in
        surface
          .scaleEffect(fades ? 1 : depth)
          .opacity(fades ? 1 - (1 - depth) * TouchLayout.padPressFade : 1)
      } keyframes: { _ in
        CubicKeyframe(TouchLayout.padPress, duration: TouchLayout.padPressIn)
        SpringKeyframe(1, duration: TouchLayout.padPressOut, spring: .smooth)
      }
      .accessibilityHidden(true)
  }

  // The face its look makes.
  @ViewBuilder private var face: some View {
    switch look {
    case .flat: PadFlatFace()
    case .slab: PadSlabFace()
    case .glass: PadGlassFace()
    case .well: PadWellFace()
    }
  }

  // How far in from its edge its face is, which the corner stands inside.
  private var inset: EdgeInsets {
    switch look {
    case .slab: PadSlabFace.inset
    case .glass: PadGlassFace.inset
    case .flat, .well: EdgeInsets()
    }
  }
}

#if DEBUG
  #Preview("Each look, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PadLook.allCases, id: \.self) { look in
          TrackpadSurface(presses: 0, places: PadPlacesState())
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
            .environment(\.padLook, look)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
