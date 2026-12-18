import SwiftUI

/// The pad's flat face: one surface a half step lighter than the page, finely grained, with one crisp hairline round
/// it, stronger where Increase Contrast asks.
struct PadFlatFace: View {
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    PadFaceLayout.shape
      .fill(Colors.padSlab)
      .overlay {
        PadGrainFill()
      }
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(
            contrast == .increased ? Colors.padEdgeStrong : Colors.padEdge,
            lineWidth: ControlLayout.hairline
          )
      }
  }
}

#if DEBUG
  #Preview("Today's face, light and dark") {
    LightAndDark {
      PadFlatFace()
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
        .padding()
        .background(Colors.page)
    }
  }
#endif
