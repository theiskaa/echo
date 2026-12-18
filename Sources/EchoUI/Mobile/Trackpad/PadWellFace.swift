import SwiftUI

/// The pad as a well sunk into the page, as a MacBook's trackpad in its palm rest: a floor distinctly deeper than the
/// page, finely grained, clearly shaded inside its top edge where the page overhangs it, lit along its lower lip where
/// the chamfer catches the light, and cut by a crisp rim, darkest along its top. With Reduce Transparency its floor is
/// plain, and with Increase Contrast its rim is stronger.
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
          .strokeBorder(rim, lineWidth: PadFaceLayout.rim)
      }
  }

  // The light along the lower lip, rising from nothing partway down.
  private var lip: LinearGradient {
    LinearGradient(colors: [.clear, Colors.padWellLip], startPoint: PadFaceLayout.lipStart, endPoint: .bottom)
  }

  // The rim, darkest along its top; one strong line where Increase Contrast asks.
  private var rim: LinearGradient {
    guard contrast != .increased else {
      return LinearGradient(colors: [Colors.padEdgeStrong], startPoint: .top, endPoint: .bottom)
    }
    return LinearGradient(colors: [Colors.padWellRimTop, Colors.padWellRimFoot], startPoint: .top, endPoint: .bottom)
  }
}
