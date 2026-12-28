import SwiftUI

extension View {
  /// Sets the view on a panel of its own in Settings' column, as the control shortcut stands on iOS: the colour and
  /// the corner of the sheet's other cards.
  ///
  /// - Returns: The view on its panel.
  func panelGround() -> some View {
    background(Colors.listCard, in: RoundedRectangle(cornerRadius: Radius.group, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: Radius.group, style: .continuous)
          .strokeBorder(Colors.groupStroke, lineWidth: ControlLayout.hairline)
      }
  }
}
