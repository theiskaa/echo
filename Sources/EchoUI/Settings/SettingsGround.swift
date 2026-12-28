import SwiftUI

/// A ground of its own on a page of the Mac's Settings (``SwiftUI/View/settingsCard(inset:)``,
/// ``SwiftUI/View/settingsInset()``): its colour to its corner, with an edge only while the person has asked macOS for
/// more contrast, as a group's there has.
struct SettingsGround: ViewModifier {
  let ground: Color
  let radius: CGFloat
  @Environment(\.colorSchemeContrast) private var contrast

  func body(content: Content) -> some View {
    content
      .background(ground, in: shape)
      .overlay {
        shape
          .strokeBorder(FormLook.settings.stroke(contrast), lineWidth: ControlLayout.hairline)
          .allowsHitTesting(false)
      }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: radius, style: .continuous)
  }
}
