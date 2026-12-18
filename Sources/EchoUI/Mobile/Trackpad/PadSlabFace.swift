import SwiftUI

/// The pad as a machined slab standing off the page, as a Magic Trackpad: a face of glass, cool silver-white in light
/// and black in dark, finely grained with a faint sheen across it, set in an aluminium chamfer lit along its top and
/// shaded along its lower lip, with a crisp line round it and a real shadow on the page. With Reduce Transparency its
/// face is plain, and with Increase Contrast its line is stronger.
struct PadSlabFace: View {
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    PadFaceLayout.shape
      .fill(chamfer)
      .shadow(color: Colors.padSlabContact, radius: PadFaceLayout.slabContactRadius, y: PadFaceLayout.slabContactDrop)
      .shadow(color: Colors.padSlabShadow, radius: PadFaceLayout.slabShadowRadius, y: PadFaceLayout.slabShadowDrop)
      .overlay {
        PadFaceLayout.slabFace
          .fill(face)
          .overlay {
            if !reduceTransparency {
              PadFaceLayout.slabFace
                .fill(sheen)
            }
          }
          .overlay {
            PadGrainFill()
              .clipShape(PadFaceLayout.slabFace)
          }
          .padding(PadSlabFace.inset)
      }
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(
            contrast == .increased ? Colors.padEdgeStrong : Colors.padSlabEdge,
            lineWidth: ControlLayout.hairline
          )
      }
  }

  /// How far in from the slab's edge its face is: the chamfer's width, and more at its foot.
  static let inset = EdgeInsets(
    top: PadFaceLayout.chamfer,
    leading: PadFaceLayout.chamfer,
    bottom: PadFaceLayout.chamferFoot,
    trailing: PadFaceLayout.chamfer
  )

  // The chamfer: lit along its top, turning to its lower lip's shade.
  private var chamfer: LinearGradient {
    LinearGradient(
      stops: [
        .init(color: Colors.padChamferLit, location: .zero),
        .init(color: Colors.padChamferMid, location: PadFaceLayout.chamferTurn),
        .init(color: Colors.padChamferLip, location: 1),
      ],
      startPoint: .top,
      endPoint: .bottom
    )
  }

  // The face, lit from above.
  private var face: LinearGradient {
    LinearGradient(colors: [Colors.padSlabTop, Colors.padSlabFoot], startPoint: .top, endPoint: .bottom)
  }

  // The faint band of light across the glass, from its upper left to its lower right.
  private var sheen: LinearGradient {
    let band = PadFaceLayout.sheen
    return LinearGradient(
      stops: [
        .init(color: .clear, location: band[0]),
        .init(color: Colors.padSlabSheen, location: band[1]),
        .init(color: .clear, location: band[2]),
      ],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
  }
}
