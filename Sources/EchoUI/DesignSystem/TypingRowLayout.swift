import SwiftUI

/// The typing row's sizes, the way Messages types: Live · Line leading, then a field whose last line every piece of the
/// row is centred on. The switch and the field's single line are one height, the switch's own, and the field's two
/// circles stand inside it as the switch's segments stand inside the switch, so the switch's words, the field's words
/// and the circles' glyphs share one centre line; as the field grows upward, everything stays on its last line. Pure.
enum TypingRowLayout {
  /// The widest the row stands with no keys row under it, centred in its room, so on a wide one its words and its
  /// buttons stay near each other rather than at the room's two ends. Over the keys row it takes the row's span.
  static let column: CGFloat = 600
  /// Between the row's pieces: the switch or Discard and the field, the words and the circles, and the two circles;
  /// the gap between the keys row's cards, and between the row and the keys row.
  static let gap = KeyRowLayout.cardGap
  /// Inside the field round its circles, as inside the switch round its segments.
  static let inset = Spacing.xxs
  /// Where the field's words start, as far in as a segment's words stand in the switch.
  static let textInset = inset + Spacing.m
  /// The most lines the field grows to; past them it shows the last ones, the end in sight.
  static let mostLines = 4
  /// The caret's width.
  static let caret: CGFloat = 2

  /// How wide the row stands over the keys row: the row's cards' span, edge to edge, so the switch's leading edge is
  /// the first card's and the field's trailing edge the last card's, and both centre on one line, as the cards do
  /// where they fit; the row's whole width where its middle scrolls.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The keys row's width.
  /// - Returns: The width.
  static func width(over row: KeyRowFit.Layout, in width: CGFloat) -> CGFloat {
    row.span(in: width)
  }

  /// The switch's height, and the field's at one line: a segment's height, or a line of the words where that is more,
  /// with the switch's inset above and below.
  ///
  /// - Parameter text: A line of the words' height.
  /// - Returns: The height.
  static func line(text: CGFloat) -> CGFloat {
    max(ControlLayout.segment, text) + inset * 2
  }

  /// A circle's side in the field: the field's single line less its inset above and below, as a segment's in the
  /// switch.
  ///
  /// - Parameter text: A line of the words' height.
  /// - Returns: The side.
  static func circle(text: CGFloat) -> CGFloat {
    line(text: text) - inset * 2
  }

  /// Above and below the field's words: what centres one line in the field's single line.
  ///
  /// - Parameter text: A line of the words' height.
  /// - Returns: The padding.
  static func textPadding(text: CGFloat) -> CGFloat {
    (line(text: text) - text) / 2
  }

  /// The field's height with `lines` lines of words, up to ``mostLines``.
  ///
  /// - Parameters:
  ///   - text: A line of the words' height.
  ///   - lines: How many lines the words take.
  /// - Returns: The height.
  static func field(text: CGFloat, lines: Int) -> CGFloat {
    let shown = CGFloat(min(max(lines, 1), mostLines))
    return shown * text + textPadding(text: text) * 2
  }

  /// How high above the field's foot a circle's middle stands, bottom-aligned inside the field: half the single line,
  /// the middle of the last line of words.
  ///
  /// - Parameter text: A line of the words' height.
  /// - Returns: The height.
  static func circleMiddle(text: CGFloat) -> CGFloat {
    inset + circle(text: text) / 2
  }

  /// How high above the field's foot the last line of words has its middle.
  ///
  /// - Parameter text: A line of the words' height.
  /// - Returns: The height.
  static func lastLineMiddle(text: CGFloat) -> CGFloat {
    textPadding(text: text) + text / 2
  }
}
