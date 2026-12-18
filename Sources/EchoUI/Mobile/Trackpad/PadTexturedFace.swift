import SwiftUI

/// The pad's flat face, textured: today's surface with a texture across it (``PadTextureTile``) and a clear border
/// round it, stronger where Increase Contrast asks. The texture is drawn opaque over the face, so Reduce Transparency
/// keeps it as it is.
struct PadTexturedFace: View {
  /// The texture across the face.
  let texture: PadTexture
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.colorScheme) private var scheme
  @Environment(\.displayScale) private var displayScale
  // The texture's tile, made once for each texture, appearance and scale.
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
      .task(id: Made(texture: texture, dark: scheme == .dark, scale: displayScale)) {
        tile = PadTextureTile.image(texture, dark: scheme == .dark, scale: displayScale)
      }
  }

  // What the tile is made for.
  private struct Made: Equatable {
    let texture: PadTexture
    let dark: Bool
    let scale: CGFloat
  }
}

#if DEBUG
  #Preview("Each texture, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach(PadTexture.allCases, id: \.self) {
          PadTexturedFace(texture: $0)
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
