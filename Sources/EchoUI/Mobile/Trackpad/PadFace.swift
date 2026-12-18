import SwiftUI

/// The pad's flat face: a plain fill with one clear border round it, the same weight on all four sides and stronger
/// where Increase Contrast asks. Nothing on it is lit, shaded or textured.
struct PadFace: View {
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.displayScale) private var displayScale

  var body: some View {
    PadFaceLayout.shape
      .fill(Colors.padSlab)
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(
            contrast == .increased ? Colors.padBorderStrong : Colors.padBorder,
            lineWidth: PadFaceLayout.border(at: displayScale)
          )
      }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      PadFace()
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
        .padding()
        .background(Colors.page)
    }
  }
#endif
