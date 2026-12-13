import SwiftUI

extension View {
  /// Sets the view on a panel of its own in Settings' column, as the control shortcut stands: on the Mac a group's
  /// face, standing off Settings' ground; on iOS a step off the sheet's group, with a larger corner. A hairline edge
  /// either way.
  ///
  /// - Returns: The view on its panel.
  func panelGround() -> some View {
    background {
      RoundedRectangle(cornerRadius: SettingsLayout.panelRadius, style: .continuous)
        .fill(Palette.panel)
        .elevation(.panel)
    }
    .overlay {
      RoundedRectangle(cornerRadius: SettingsLayout.panelRadius, style: .continuous)
        .strokeBorder(Palette.panelStroke, lineWidth: ControlLayout.hairline)
    }
  }
}
