import SwiftUI

/// The pad's fine grain (``PadGrain``) over a face in its shape, as a trackpad's matte glass; none with Reduce
/// Transparency, where the face is its plain fill alone.
struct PadGrainFill: View {
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
  @Environment(\.colorScheme) private var scheme
  @Environment(\.displayScale) private var displayScale

  var body: some View {
    if !reduceTransparency, let grain = PadGrain.image(scheme, scale: displayScale) {
      PadFaceLayout.shape
        .fill(ImagePaint(image: grain))
    }
  }
}

#if DEBUG
  #Preview("Today's grain, light and dark") {
    LightAndDark {
      PadGrainFill()
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
        .padding()
        .background(Colors.page)
    }
  }
#endif
