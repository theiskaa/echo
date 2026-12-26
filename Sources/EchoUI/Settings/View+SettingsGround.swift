import SwiftUI

extension View {
  /// Stands the view on a card of its own on a page of the Mac's Settings, as one of two side by side: inset, on a
  /// group's ground, and as large as its room, so two in a line end together.
  ///
  /// - Parameter inset: How far the view stands in from the card's sides.
  /// - Returns: The card.
  func settingsCard(inset: CGFloat = SettingsLayout.cardInset) -> some View {
    padding(inset)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .modifier(SettingsGround(ground: Colors.settingsGroup, radius: SettingsLayout.groupRadius))
  }

  /// Stands a drawing on a ground inside a card or a group there: the page's own, a step back from the group's.
  ///
  /// - Returns: The drawing on its ground.
  func settingsInset() -> some View {
    modifier(SettingsGround(ground: Colors.settingsPage, radius: SettingsLayout.insetRadius))
  }
}
