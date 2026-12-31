import SwiftUI

/// The typing row's sizes, the way Messages types: Live · Line leading while nothing is written, then a field whose
/// last line every piece in it is centred on. The switch and the field's single line are one height, the switch's own,
/// and the field's two circles stand inside it as the switch's segments stand inside the switch, so the switch's words,
/// the field's words and the circles' glyphs share one centre line; as the field grows upward, Discard and the circles
/// stay on its last line. Pure.
enum TypingRowLayout {
  /// The widest the row stands with no keys row under it, centred in its room, so on a wide one its words and its
  /// buttons stay near each other rather than at the room's two ends. Over the keys row it takes the row's span
  /// (``KeyRowParting/strip(_:in:fold:)``), so the switch's leading edge is the first card's and the field's trailing
  /// edge the last card's, or the fold's where one runs down through the row.
  static let column: CGFloat = 600
  /// The least it takes beside a fold before it takes that whole side: the narrowest iPhone's width, which it is laid
  /// out for. Not measured.
  static let leastBesideFold: CGFloat = 320
  /// Between the row's pieces: the switch and the field, Discard, the words and the circles, and the two circles;
  /// the gap between the keys row's cards, and between the row and the keys row.
  static let gap = KeyRowLayout.cardGap
  /// Inside the field round its circles, as inside the switch round its segments.
  static let inset = Spacing.xxs
  /// Where the field's placeholder starts, and its words but for Discard before them, as far in as a segment's words
  /// stand in the switch.
  static let textInset = inset + Spacing.m
  /// The most lines the field grows to; past them it shows the last ones, the end in sight.
  static let mostLines = 4
  /// The most the lines kept apart over the field take before they scroll: a heading and three lines at the usual text
  /// size, which leaves the picture in sight over a small phone's keyboard.
  static let mostKept: CGFloat = 160
  /// The least they keep at the usual text size, a line and a half, so it shows that they scroll. Not measured.
  static let leastKept: CGFloat = 66

  /// The most the lines kept apart take: ``mostKept`` as it grows with the text, but no more than leaves the field and
  /// the glass round them whole under the window's bar; nothing where that is less than ``leastKept``, as over the
  /// keyboard of a small phone held sideways, until the field or the keyboard makes room.
  ///
  /// - Parameters:
  ///   - most: ``mostKept`` at the person's text size.
  ///   - room: The room over what the strip stands on.
  ///   - under: What stands under them: the field, and the note.
  /// - Returns: The height.
  static func kept(_ most: CGFloat, in room: CGFloat, over under: CGFloat) -> CGFloat {
    let glass = KeyRowLayout.stripPadding.top + KeyRowLayout.stripPadding.bottom
    let least = leastKept * most / mostKept
    let left = min(most, room - under - KeyRowLayout.lift - glass)
    return left < least ? .zero : left
  }
  /// The hidden ruler's words in the field (``TypingWordsLayout``): the most lines, empty, which set in the words' type
  /// measure the most the words stand tall.
  static let ruler = String(repeating: "\n", count: mostLines - 1)
  /// The caret's width.
  static let caret: CGFloat = 2
  /// How strong the wash behind selected words is. Set by eye and not measured: at 0.2 it hardly showed in the dark.
  static let selected = 0.3
  /// How much of a line's height the last line in the field fades over where words go on under it. Set by eye and not
  /// measured: less than the half the top line fades over, as the letters stand low in a line.
  static let footFade = 0.3

  /// How far under the field's foot words taller than it end, so the caret's line stays in sight: none while it stands
  /// among the last lines, else what puts the line before it at the field's top, where that fades.
  ///
  /// - Parameters:
  ///   - words: The words' height.
  ///   - room: The field's.
  ///   - caret: The top of the caret's line, from the words' own; nil with no caret.
  ///   - line: A line's height.
  /// - Returns: How far.
  static func lowered(_ words: CGFloat, in room: CGFloat, caret: CGFloat?, line: CGFloat) -> CGFloat {
    guard let caret, words > room else {
      return .zero
    }
    let over = words - room
    return min(max(over - (caret - line), .zero), over)
  }

  /// Where the row stands with no keys row under it: centred, as wide as ``column`` or the room. With a fold down
  /// through the room it stands where it does over the row (``KeyRowParting/strip(_:in:fold:)``).
  ///
  /// - Parameter width: The room's width.
  /// - Returns: The span.
  static func column(in width: CGFloat) -> ClosedRange<CGFloat> {
    let across = min(column, width)
    let start = (width - across) / 2
    return start...(start + across)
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
}
