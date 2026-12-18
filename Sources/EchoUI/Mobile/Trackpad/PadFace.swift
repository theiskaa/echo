import SwiftUI

/// The pad's flat face: its surface etched with fine specks (``PadEtching``) and one clear border round it, the same
/// weight on all four sides and stronger where Increase Contrast asks. Nothing on it is lit or shaded. The etching is
/// drawn opaque over the face, so Reduce Transparency keeps it as it is.
struct PadFace: View {
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.colorScheme) private var scheme
  @Environment(\.displayScale) private var displayScale
  // The etching's tile, made once for each appearance and scale.
  @State private var tile: Image?

  var body: some View {
    PadFaceLayout.shape
      .fill(Colors.padSlab)
      .overlay {
        if let tile {
          PadFaceLayout.shape
            .fill(ImagePaint(image: tile))
        }
      }
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(
            contrast == .increased ? Colors.padBorderStrong : Colors.padBorder,
            lineWidth: PadFaceLayout.border(at: displayScale)
          )
      }
      .task(id: Made(dark: scheme == .dark, scale: displayScale)) {
        tile = PadEtching.image(dark: scheme == .dark, scale: displayScale)
      }
  }

  // What the tile is made for.
  private struct Made: Equatable {
    let dark: Bool
    let scale: CGFloat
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
