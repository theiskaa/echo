import SwiftUI

/// The pad as a well sunk into the page, as a MacBook's trackpad in its palm rest: a floor a step deeper than the page,
/// finely grained, shaded inside its top edge where the page overhangs it, and lit along its lower lip where the
/// chamfer catches the light. With Reduce Transparency its floor is plain, and with Increase Contrast its rim is
/// stronger.
struct PadWellFace: View {
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    PadFaceLayout.shape
      .fill(
        Colors.padWellFloor
          .shadow(
            .inner(color: Colors.padWellShade, radius: PadFaceLayout.wellShadeRadius, y: PadFaceLayout.wellShadeDrop)
          )
      )
      .overlay {
        PadGrainFill()
      }
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(lip, lineWidth: PadFaceLayout.lip)
      }
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(
            contrast == .increased ? Colors.padEdgeStrong : Colors.padWellEdge,
            lineWidth: ControlLayout.hairline
          )
      }
  }

  // The light along the lower lip, rising from nothing partway down.
  private var lip: LinearGradient {
    LinearGradient(colors: [.clear, Colors.padWellLip], startPoint: PadFaceLayout.lipStart, endPoint: .bottom)
  }
}
