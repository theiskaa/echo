import SwiftUI

extension FullScreenLayout {
  /// How far down the glass both sides start (``top(of:in:over:)``), by what they bring, out or away, so what stands
  /// on the picture makes way as they come and not after. Take Control's card counts as tall as the tools' it gives
  /// way to, so what makes way for the one stays as the other comes.
  ///
  /// - Parameters:
  ///   - state: The sides.
  ///   - cards: The keys they hold.
  ///   - swapped: Whether the shortcut keys show, else the person's.
  ///   - windows: Whether the button of the Mac's windows stands over the keys.
  ///   - key: A key's height, as scaled.
  ///   - height: The glass's height.
  ///   - clear: What the sides keep clear of.
  ///   - foot: How much of the foot over that they stand over.
  /// - Returns: How far.
  static func sidesTop(
    _ state: FullScreenSidesState?,
    cards: RailKeys.Cards,
    swapped: Bool,
    windows: Bool,
    key: CGFloat,
    height: CGFloat,
    clear: EdgeInsets,
    foot: CGFloat
  ) -> CGFloat {
    let room = max(.zero, height - clear.top - clear.bottom)
    let button = RailLayout.width(key: key) + RailLayout.spacing
    let heights = [state?.leading, state?.trailing]
      .compactMap { side -> CGFloat? in
        guard let side else {
          return nil
        }
        let over = side.exits || windows ? button : .zero
        let left = room - foot - over
        switch side.content {
        case .exit:
          return RailLayout.width(key: key)
        case .keys:
          let lines = KeyRowFit.rail(height: left, key: key, lines: cards.keys.count)
          return over + lines.card(filled: cards.filled(swapped: swapped))
        case .tools, .ways:
          return over + min(left, KeyRowFit.key(key) * CGFloat(cards.tools.count) + KeyRowLayout.padding * 2)
        }
      }
    return clear.top + top(of: heights, in: room, over: foot)
  }
}
