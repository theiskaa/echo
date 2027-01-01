import SwiftUI

/// The stats on the pad under an iOS picture: their card's sizes, and when the pad holds it. Pure.
enum PadStatsLayout {
  /// The most the card spreads: across any iPhone's pad, the widest of which, a folded Duo's, gives it 433 pt, and on
  /// an iPad's a card at its end.
  static let width: CGFloat = 440
  /// Inside the card, round its numbers.
  static let padding = EdgeInsets(top: 10, leading: 14, bottom: 12, trailing: 14)
  /// Between the numbers and the line under them, and between that and the grid.
  static let ruleGap: CGFloat = 10
  /// Between the grid's two columns: as little as keeps them side by side on a 320 pt iPhone's pad.
  static let columnGap = Spacing.l
  /// Between two lines of the grid.
  static let lineGap: CGFloat = 6
  /// Between a number and its unit.
  static let unitGap: CGFloat = 4
  /// The text sizes the card tries, the person's first, up to the largest it shows: the first at which every value fits
  /// is every value's, so none is smaller than the one beside it.
  ///
  /// - Parameter size: The text's size.
  /// - Returns: The sizes, largest first.
  static func sizes(at size: DynamicTypeSize) -> [DynamicTypeSize] {
    DynamicTypeSize.allCases
      .filter { $0 <= min(size, largestText) }
      .reversed()
  }

  /// How small a line across the grid may shrink, of its size, before it is cut, as it may be long.
  static let leastScale: CGFloat = 0.45
  /// The largest text the card shows, past which its three numbers no longer stand side by side.
  static let largestText = DynamicTypeSize.accessibility1
  /// The room kept under the card while the person watches: the pad's words, round their gap.
  static let wordsRoom: CGFloat = 56
  /// The least room for those words with the symbol over them (``WatchedPad``).
  static let symbolRoom =
    wordsRoom + WatchingBarLayout.deckTile + WatchingBarLayout.deckTileGap * 3
  /// The same where Take Control stands over those words.
  static let takeRoom: CGFloat = 108

  /// What the card takes of the pad, the gap to the next card included.
  ///
  /// - Parameters:
  ///   - brief: Whether only its numbers show, as while the person controls the Mac.
  ///   - size: The text's size.
  /// - Returns: The room, in points.
  static func room(brief: Bool, at size: DynamicTypeSize) -> CGFloat {
    (brief ? 74 : 197) + grown(brief: brief, at: size)
  }

  // How much taller the card stands than at the text's usual size, where its numbers alone take 64 pt and it takes 187
  // whole on an iPhone and 189 on an iPad, measured on iOS 27.
  private static func grown(brief: Bool, at size: DynamicTypeSize) -> CGFloat {
    switch size {
    case ...DynamicTypeSize.large: .zero
    case .xLarge: brief ? 5 : 16
    case .xxLarge: brief ? 10 : 33
    case .xxxLarge: brief ? 15 : 51
    default: brief ? 26.5 : 87
    }
  }

  /// The least height of a pad the card stands on: with only its numbers, those clear of the mark in the pad's corner,
  /// so Echo's keyboard, which leaves an upright iPhone's pad 103 pt under a 16:10 display, doesn't send them onto the
  /// picture; whole, its numbers over the pad's words. At the text's usual size the numbers end 72 pt down on an iPhone
  /// and 72.5 on an iPad, measured on iOS 27, and the mark is in the pad's last 30.
  ///
  /// - Parameters:
  ///   - brief: Whether only its numbers show, as while the person controls the Mac.
  ///   - size: The text's size.
  /// - Returns: The height, in points.
  static func leastPad(brief: Bool, at size: DynamicTypeSize) -> CGFloat {
    (brief ? 102.5 : 180) + grown(brief: true, at: size)
  }

  /// The least height of a pad that has room under the numbers for what it says while its lock holds a drag
  /// (``PadNote``), clear of the pad's foot, or while the view is zoomed, of the map's buttons there. On a lower one
  /// the numbers make way for it.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the view is zoomed past Fit.
  ///   - size: The text's size.
  /// - Returns: The height, in points.
  static func leastOverNote(zoomed: Bool, at size: DynamicTypeSize) -> CGFloat {
    let note = CornerCardLayout.padInset + room(brief: true, at: size) + MainLayout.hintHeight
    let buttons = zoomed ? ZoomHintLook.button + ZoomHintLook.mapInset : .zero
    return note + CornerCardLayout.padInset + buttons
  }

  /// Whether the stats stand on the pad rather than on the picture: where one shows, tall enough, and the trackpad's
  /// lesson isn't on it.
  ///
  /// - Parameters:
  ///   - pad: The pad as it is drawn; nil while none is.
  ///   - brief: Whether only their numbers show, as while the person controls the Mac.
  ///   - lesson: Whether the trackpad's lesson runs.
  ///   - size: The text's size.
  /// - Returns: Whether they do.
  static func onPad(_ pad: CGRect?, brief: Bool, lesson: Bool, at size: DynamicTypeSize) -> Bool {
    guard let pad, !lesson else {
      return false
    }
    return pad.height >= leastPad(brief: brief, at: size)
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
  /// - Parameter heights: Each card's height; nil for one that isn't there.
  /// - Returns: Their height; nil with none.
  static func cards(_ heights: CGFloat?...) -> CGFloat? {
    let there = heights.compactMap(\.self)
    guard !there.isEmpty else {
      return nil
    }
    return there.reduce(.zero, +) + CornerCardLayout.noteGap * CGFloat(there.count - 1)
  }
}
