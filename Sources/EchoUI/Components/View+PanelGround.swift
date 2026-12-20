import SwiftUI

extension View {
  /// Sets the view on a panel of its own in Settings' column, as the control shortcut stands: on the Mac a group's
  /// face; on iOS a step off the sheet's group, with a larger corner and a hairline edge.
  ///
  /// - Returns: The view on its panel.
  func panelGround() -> some View {
    background(Colors.panel, in: RoundedRectangle(cornerRadius: SettingsLayout.panelRadius, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: SettingsLayout.panelRadius, style: .continuous)
          .strokeBorder(Colors.panelStroke, lineWidth: ControlLayout.hairline)
      }
  }
}
