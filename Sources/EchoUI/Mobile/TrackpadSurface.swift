import SwiftUI

/// The trackpad under the picture: one surface as wide as the picture, with its corner, set a little into the page,
/// darkening a touch to its foot, its top edge lit and a hairline round it. It is the trackpad while the person
/// controls in Trackpad mode, and what the watching card stands on before. A tap to click dips it for a moment, as a
/// trackpad gives under a press; with Reduce Motion it only dims for that moment. While it is the trackpad its own
/// places show on it (``PadPlacesView``).
struct TrackpadSurface: View {
  /// Counts the taps that clicked on it: each new one dips it.
  let presses: Int
  /// Its corner and strip; nil while it shows none, as under the watching card.
  var places: PadPlacesState?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    shape
      .fill(
        LinearGradient(colors: [Palette.padTop, Palette.padFoot], startPoint: .top, endPoint: .bottom)
          .shadow(.inner(color: Palette.padShade, radius: TouchLayout.padShade, y: TouchLayout.padShadeDrop))
      )
      .overlay {
        shape
          .strokeBorder(Palette.padEdge, lineWidth: ControlLayout.hairline)
      }
      .overlay {
        if let places {
          PadPlacesView(state: places)
            .clipShape(shape)
            .transition(.opacity)
        }
      }
      .overlay(alignment: .top) {
        // The lit top edge, inside the corner's curve.
        Palette.padHighlight
          .frame(height: TouchLayout.padHighlight)
          .padding(.horizontal, TouchLayout.padCorner)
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

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: TouchLayout.padCorner, style: .continuous)
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      TrackpadSurface(presses: 0)
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
        .padding()
        .background(Palette.page)
    }
  }
#endif
