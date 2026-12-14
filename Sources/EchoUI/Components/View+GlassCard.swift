import SwiftUI

extension View {
  /// Liquid Glass behind small chrome: the panel, the prompt, the banner and the switch prompt. Over the picture only
  /// for the switch prompt, which asks before the picture goes.
  ///
  /// - Parameter radius: The card's corner radius.
  /// - Returns: The view on glass.
  func glassCard(radius: CGFloat) -> some View {
    glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius))
  }

  /// Liquid Glass behind a card that opens over other glass sharing one container, as More's tray and the panel of the
  /// Mac's commands over the keys row: in a container of its own, so its glass never joins theirs, a callout over it
  /// stays a card of its own, and its coming, going and changing never make their glass morph and draw again. Its
  /// transition then plays as told, where in theirs the glass would take the container's own longer morph instead.
  ///
  /// - Parameter radius: The card's corner radius.
  /// - Returns: The view on glass of its own.
  func glassCardApart(radius: CGFloat) -> some View {
    GlassEffectContainer {
      glassCard(radius: radius)
    }
  }
}
