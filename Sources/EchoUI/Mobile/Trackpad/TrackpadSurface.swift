import SwiftUI

/// The trackpad under the picture: one flat surface as wide as the picture and with its corner, flush with it, its
/// face as its texture makes it (``PadTexture``) and nothing printed on it. It is the trackpad while the person
/// controls in Trackpad mode, and what the watching card stands on before. A tap to click dips it for a moment, as a
/// trackpad gives under a press; with Reduce Motion it only dims for that moment. While it is the trackpad its corner
/// is engraved in its face (``PadPlacesView``).
struct TrackpadSurface: View {
  /// Counts the taps that clicked on it: each new one dips it.
  let presses: Int
  /// Its corner; nil while it shows none, as under the watching card.
  var places: PadPlacesState?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.padTexture) private var texture

  var body: some View {
    face
      .overlay {
        if let places {
          PadPlacesView(state: places)
            .clipShape(PadFaceLayout.shape)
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

  // The face its texture makes: today's, or a textured one.
  @ViewBuilder private var face: some View {
    switch texture {
    case .today: PadFlatFace()
    case .grain, .dots, .lines, .etched: PadTexturedFace(texture: texture)
    }
  }
}

#if DEBUG
  #Preview("Each texture, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PadTexture.allCases, id: \.self) { texture in
          TrackpadSurface(presses: 0, places: PadPlacesState())
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
            .environment(\.padTexture, texture)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
