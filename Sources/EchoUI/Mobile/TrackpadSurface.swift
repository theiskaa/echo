import SwiftUI

/// The surface under the picture, set into the room a step darker than the page, with its top edge lit and a hairline
/// round it: the trackpad while the person controls in Trackpad mode, and what the watching card stands on before. A
/// tap to click dips it for a moment, as a trackpad gives under a press; with Reduce Motion it only dims for that
/// moment. Until a finger first moves the pointer on it, it says what it is at its foot.
struct TrackpadSurface: View {
  /// Counts the taps that clicked on it: each new one dips it.
  let presses: Int
  /// The word at its foot; nil for none.
  var word: String?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    shape
      .fill(LinearGradient(colors: [Palette.padTop, Palette.padFoot], startPoint: .top, endPoint: .bottom))
      .overlay {
        shape
          .strokeBorder(Palette.cardStroke, lineWidth: ControlLayout.hairline)
      }
      .overlay(alignment: .top) {
        // The lit top edge, inside the corner's curve.
        Palette.padHighlight
          .frame(height: TouchLayout.padHighlight)
          .padding(.horizontal, TouchLayout.padCorner)
      }
      .overlay(alignment: .bottom) {
        if let word {
          Text(word)
            .font(Typography.caption)
            .foregroundStyle(.tertiary)
            .padding(.bottom, TouchLayout.padWordBottom)
            .transition(.opacity)
        }
      }
      .padding(.horizontal, TouchLayout.padInset)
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
      TrackpadSurface(presses: 0, word: "Trackpad")
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
        .padding(.vertical)
        .background(Palette.page)
    }
  }
#endif
