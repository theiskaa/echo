import SwiftUI

/// The trackpad under the picture: one flat surface as wide as the picture and with its corner, flush with it, its
/// face etched (``PadFace``) and nothing printed on it. It is the trackpad while the person controls in Trackpad
/// mode, and what the watching card stands on before. A tap to click tints its face for a moment, flat, and dips it a
/// little, as a trackpad gives under a press; with Reduce Motion it only tints. While it is the trackpad its corner is
/// engraved in its face (``PadPlacesView``).
struct TrackpadSurface: View {
  /// Counts the taps that clicked on it: each new one tints and dips it.
  let presses: Int
  /// Its corner; nil while it shows none, as under the watching card.
  var places: PadPlacesState?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    PadFace()
      .overlay {
        if let places {
          PadPlacesView(state: places)
            .clipShape(PadFaceLayout.shape)
            .transition(.opacity)
        }
      }
      .keyframeAnimator(initialValue: PadPress(), trigger: presses) { [still = reduceMotion] surface, press in
        surface
          .overlay {
            PadFaceLayout.shape
              .fill(Colors.padPressTint)
              .opacity(press.tint)
          }
          .scaleEffect(still ? 1 : press.scale)
      } keyframes: { _ in
        PadPress.click
      }
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      TrackpadSurface(presses: 0, places: PadPlacesState())
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
        .padding()
        .background(Colors.page)
    }
  }
#endif
