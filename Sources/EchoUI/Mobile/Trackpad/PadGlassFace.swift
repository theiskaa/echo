import SwiftUI

/// The pad as a pane of the system's Liquid Glass resting in a tray: tinted so it reads in light, its
/// rim lit at its upper left and lower right, with a crisp line round the tray and its shadow on the page. Reduce
/// Transparency makes the glass frosted, as everywhere, and drops its lit rim; with Increase Contrast the line round it
/// is stronger.
struct PadGlassFace: View {
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    PadFaceLayout.shape
      .fill(tray)
      .shadow(color: Colors.padGlassShadow, radius: PadFaceLayout.glassShadowRadius, y: PadFaceLayout.glassShadowDrop)
      .overlay {
        Color.clear
          .glassEffect(.regular.tint(Colors.padGlassTint), in: PadFaceLayout.glassPane)
          .padding(PadFaceLayout.glassInset)
      }
      .overlay {
        if !reduceTransparency {
          PadFaceLayout.glassPane
            .strokeBorder(
              AngularGradient(stops: PadFaceLayout.glassRimAngles, center: .center),
              lineWidth: PadFaceLayout.glassRim
            )
            .padding(PadFaceLayout.glassInset)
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

  /// How far in from the pad's edge the glass is.
  static let inset = EdgeInsets(
    top: PadFaceLayout.glassInset,
    leading: PadFaceLayout.glassInset,
    bottom: PadFaceLayout.glassInset,
    trailing: PadFaceLayout.glassInset
  )

  // The tray, lit at its top.
  private var tray: LinearGradient {
    LinearGradient(colors: [Colors.padGlassTrayTop, Colors.padGlassTrayFoot], startPoint: .top, endPoint: .bottom)
  }
}
