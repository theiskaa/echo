import SwiftUI

/// The stats on the pad under an iOS picture: their card's sizes, and when the pad holds it. Pure.
enum PadStatsLayout {
  /// The most the card spreads: across any iPhone's pad, and on an iPad's a card at its end.
  static let width: CGFloat = 430
  /// Inside the card, round its numbers.
  static let padding = EdgeInsets(top: 10, leading: 14, bottom: 12, trailing: 14)
  /// Between the numbers and the line under them, and between that and the grid.
  static let ruleGap: CGFloat = 10
  /// Between the grid's two columns.
  static let columnGap: CGFloat = 24
  /// Between two lines of the grid.
  static let lineGap: CGFloat = 6
  /// Between a number and its unit.
  static let unitGap: CGFloat = 4
  /// How small a value may shrink, of its size, before it is cut: at the largest text, "2880 × 1800" beside its label
  /// in half a phone's width.
  static let leastScale: CGFloat = 0.45
  /// The largest text the card shows, past which its three numbers no longer stand side by side.
  static let largestText = DynamicTypeSize.accessibility1
  /// The room kept under the card while the person watches: the pad's words, round their gap.
  static let wordsRoom: CGFloat = 56
  /// The same where Take Control stands over those words.
  static let takeRoom: CGFloat = 108
  /// The least height of a pad the card stands on: a finger's room under its numbers.
  static let leastPad: CGFloat = 180

  /// Whether the stats stand on the pad rather than on the picture: where one shows, tall enough, and the trackpad's
  /// lesson isn't on it.
  ///
  /// - Parameters:
  ///   - pad: The pad as it is drawn; nil while none is.
  ///   - lesson: Whether the trackpad's lesson runs.
  /// - Returns: Whether they do.
  static func onPad(_ pad: CGRect?, lesson: Bool) -> Bool {
    guard let pad, !lesson else {
      return false
    }
    return pad.height >= leastPad
  }

  /// The room the pad keeps under the card for what else it holds while the person watches; none while they control,
  /// when the card keeps to its numbers and the rest is the fingers'.
  ///
  /// - Parameters:
  ///   - watching: Whether the person only watches.
  ///   - take: Whether Take Control stands on the pad.
  /// - Returns: The room, in points.
  static func below(watching: Bool, take: Bool) -> CGFloat {
    guard watching else {
      return .zero
    }
    return take ? takeRoom : wordsRoom
  }

  /// How tall the cards at the pad's top stand together, from the first's top to the last's foot.
  ///
  /// - Parameters:
  ///   - stats: The stats card's height; nil while it isn't there.
  ///   - files: The files card's; nil while it isn't there.
  /// - Returns: Their height; nil with neither.
  static func cards(stats: CGFloat?, files: CGFloat?) -> CGFloat? {
    guard let stats, let files else {
      return stats ?? files
    }
    return stats + CornerCardLayout.noteGap + files
  }
}
