import SwiftUI

/// The trackpad under the picture: one made slab as wide as the picture and with its corner, flush with it, a half
/// step lighter than the page, finely grained as a Mac trackpad's matte glass, with one crisp hairline round it and
/// nothing printed on it. With Reduce Transparency it is the flat surface alone, and with Increase Contrast its edge is
/// stronger. It is the trackpad while the person controls in Trackpad mode, and what the watching card stands on
/// before. A tap to click dips it for a moment, as a trackpad gives under a press; with Reduce Motion it only dims for
/// that moment. While it is the trackpad its own places are engraved in it (``PadPlacesView``).
struct TrackpadSurface: View {
  /// Counts the taps that clicked on it: each new one dips it.
  let presses: Int
  /// Its corner and strip; nil while it shows none, as under the watching card.
  var places: PadPlacesState?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.colorScheme) private var scheme
  @Environment(\.displayScale) private var displayScale

  var body: some View {
    shape
      .fill(Palette.padSlab)
      .overlay {
        if !reduceTransparency, let grain = PadGrain.image(scheme, scale: displayScale) {
          shape
            .fill(ImagePaint(image: grain))
        }
      }
      .overlay {
        shape
          .strokeBorder(edge, lineWidth: ControlLayout.hairline)
      }
      .overlay {
        if let places {
          PadPlacesView(state: places)
            .clipShape(shape)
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

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: TouchLayout.padCorner, style: .continuous)
  }

  // The hairline round the pad, stronger where Increase Contrast asks.
  private var edge: Color {
    contrast == .increased ? Palette.padEdgeStrong : Palette.padEdge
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
