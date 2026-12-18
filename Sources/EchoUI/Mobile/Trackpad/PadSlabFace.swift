import SwiftUI

/// The pad as a machined slab standing off the page, as a Magic Trackpad: its top face lit from above and finely
/// grained, a line of light along its top, its aluminium side showing under it, and its shadow on the page. With
/// Reduce Transparency its face is plain, and with Increase Contrast its edge is stronger.
struct PadSlabFace: View {
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    ZStack(alignment: .top) {
      PadFaceLayout.shape
        .fill(Colors.padSlabSide)
        .shadow(color: Colors.padSlabContact, radius: PadFaceLayout.slabContactRadius, y: PadFaceLayout.slabContactDrop)
        .shadow(color: Colors.padSlabShadow, radius: PadFaceLayout.slabShadowRadius, y: PadFaceLayout.slabShadowDrop)
      PadFaceLayout.shape
        .fill(face)
        .overlay {
          PadGrainFill()
        }
        .overlay {
          PadFaceLayout.shape
            .strokeBorder(shine, lineWidth: PadFaceLayout.shine)
        }
        .overlay {
          PadFaceLayout.shape
            .strokeBorder(edge, lineWidth: ControlLayout.hairline)
        }
        .padding(.bottom, PadFaceLayout.slabSide)
    }
    .overlay {
      PadFaceLayout.shape
        .strokeBorder(edge, lineWidth: ControlLayout.hairline)
    }
  }

  // The face, lit from above.
  private var face: LinearGradient {
    LinearGradient(colors: [Colors.padSlabTop, Colors.padSlabFoot], startPoint: .top, endPoint: .bottom)
  }

  // The light along the face's top, fading down it.
  private var shine: LinearGradient {
    LinearGradient(colors: [Colors.padSlabShine, .clear], startPoint: .top, endPoint: PadFaceLayout.shineEnd)
  }

  // The hairline round the face and the slab, stronger where Increase Contrast asks.
  private var edge: Color {
    contrast == .increased ? Colors.padEdgeStrong : Colors.padSlabEdge
  }
}
