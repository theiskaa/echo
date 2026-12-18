import SwiftUI

/// The pad as a pane of Liquid Glass, as the system's own controls: laid over a soft fall of light it bends at its
/// rim, its rim lit at its upper left and lower right, standing off the page on a shadow, with a hairline round it,
/// stronger where Increase Contrast asks. Reduce Transparency makes the glass frosted, as everywhere, and drops its lit
/// rim.
struct PadGlassFace: View {
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    PadFaceLayout.shape
      .fill(under)
      .shadow(color: Colors.padGlassShadow, radius: PadFaceLayout.glassShadowRadius, y: PadFaceLayout.glassShadowDrop)
      .overlay {
        GlassEffectContainer {
          Color.clear
            .glassEffect(.regular.tint(Colors.padGlassTint), in: PadFaceLayout.shape)
        }
      }
      .overlay {
        if !reduceTransparency {
          PadFaceLayout.shape
            .strokeBorder(
              AngularGradient(stops: PadFaceLayout.glassRimAngles, center: .center),
              lineWidth: PadFaceLayout.glassRim
            )
        }
      }
      .overlay {
        PadFaceLayout.shape
          .strokeBorder(
            contrast == .increased ? Colors.padEdgeStrong : Colors.padGlassEdge,
            lineWidth: ControlLayout.hairline
          )
      }
  }

  // What the glass lies over: a soft fall of light from its top to its foot.
  private var under: LinearGradient {
    LinearGradient(colors: [Colors.padGlassUnderTop, Colors.padGlassUnderFoot], startPoint: .top, endPoint: .bottom)
  }
}
