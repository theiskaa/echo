import SwiftUI

extension InsettableShape {
  /// The shape as an icon's face in `colour`, standing off its ground: the colour lighter at its top, a light rim
  /// round it, and a glow of the colour under it.
  ///
  /// - Parameter colour: The icon's colour, at its foot.
  /// - Returns: The face.
  func iconFace(_ colour: Color) -> some View {
    fill(Palette.iconGround(colour))
      .shadow(
        color: colour.opacity(MobileLayout.iconGlow),
        radius: MobileLayout.iconGlowRadius,
        y: MobileLayout.iconGlowDrop
      )
      .overlay {
        strokeBorder(Palette.iconRim, lineWidth: MobileLayout.iconRim)
      }
  }
}
