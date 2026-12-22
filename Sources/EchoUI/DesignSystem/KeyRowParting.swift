import SwiftUI

/// Where the keys row's cards stand along their one line: together and centred, or, where a fold runs down through
/// the row and a card would lie on it, parted at the gap between two cards that moves them least, the cards before it
/// ending at the fold and those after it starting past it, so no key sits on the crease. The typed text's strip over
/// the row and the watching bar in its place stand by the same cards. A row no gap of which clears the fold, as one
/// whose middle card takes the whole width, stays centred. Pure.
enum KeyRowParting {
  /// The fold that runs down through a row, as the span it takes of the row's width: the first place the display
  /// divides that lies between the row's two ends, as one across the row reaches past both.
  ///
  /// - Parameters:
  ///   - divisions: The places the display reserves where it divides, with their margins, in the row's space.
  ///   - width: The row's width.
  /// - Returns: The span, or nil with no fold through the row.
  static func fold(_ divisions: [CGRect], width: CGFloat) -> ClosedRange<CGFloat>? {
    divisions
      .first { $0.minX > .zero && $0.maxX < width }
      .map { $0.minX...$0.maxX }
  }

  /// Where each card starts.
  ///
  /// - Parameters:
  ///   - widths: The cards' widths, in the order they stand.
  ///   - width: The row's width.
  ///   - gap: The gap between two cards.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: Each card's leading edge, in the row's space.
  static func starts(widths: [CGFloat], in width: CGFloat, gap: CGFloat, fold: ClosedRange<CGFloat>?) -> [CGFloat] {
    let across = span(widths, gap: gap)
    let centred = run(widths, from: (width - across) / 2, gap: gap)
    guard let fold else {
      return centred
    }
    let cards = zip(centred, widths)
    let crossed = cards.contains { start, card in
      start < fold.upperBound && start + card > fold.lowerBound
    }
    guard crossed else {
      return centred
    }
    let counts = 0...widths.count
    let parted = counts.compactMap { count -> [CGFloat]? in
      let before = span(Array(widths.prefix(count)), gap: gap)
      let after = span(Array(widths.dropFirst(count)), gap: gap)
      guard before <= fold.lowerBound, after <= width - fold.upperBound else {
        return nil
      }
      return run(Array(widths.prefix(count)), from: fold.lowerBound - before, gap: gap)
        + run(Array(widths.dropFirst(count)), from: fold.upperBound, gap: gap)
    }
    return parted.min { moved($0, from: centred) < moved($1, from: centred) } ?? centred
  }

  /// Where the row's cards stand, each from its leading to its trailing edge, those with no key left out; the row's
  /// whole width as one where its middle scrolls or stands on a line of its own.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The cards' spans, in the order they stand.
  static func cards(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> [ClosedRange<CGFloat>] {
    guard !row.scrolls, !row.stacked else {
      return [.zero...width]
    }
    let widths = row.cardWidths
    let starts = starts(widths: widths, in: width, gap: KeyRowLayout.cardGap, fold: fold)
    let cards = zip(starts, widths)
    return cards.map { $0...($0 + $1) }
  }

  /// Where the row stands, from its first card's leading edge to its last's trailing edge.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The span.
  static func span(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> ClosedRange<CGFloat> {
    let cards = cards(row, in: width, fold: fold)
    guard let first = cards.first, let last = cards.last else {
      return .zero...width
    }
    return first.lowerBound...last.upperBound
  }

  /// Where the watching bar stands in the row's place: Actions where the row's first card starts, and Take Control
  /// over the rest of the row; or, where the cards part at a fold, over the one card it opens into
  /// (``KeyRowFit/Layout/widest``), so neither lies on the crease.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  ///   - actions: How wide Actions is; nil where the bar has none.
  /// - Returns: The span of the two together, and the gap between them.
  static func watching(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?,
    actions: CGFloat?
  ) -> (span: ClosedRange<CGFloat>, gap: CGFloat) {
    let cards = cards(row, in: width, fold: fold)
    let opens = cards.dropFirst(row.left.isEmpty ? 0 : 1).first
    guard cards != self.cards(row, in: width, fold: nil), let opens else {
      return (span(row, in: width, fold: nil), KeyRowLayout.cardGap)
    }
    guard let actions, !row.left.isEmpty, let first = cards.first else {
      return (opens, KeyRowLayout.cardGap)
    }
    return (first.lowerBound...opens.upperBound, opens.lowerBound - first.lowerBound - actions)
  }

  // How wide cards a gap apart stand together.
  private static func span(_ widths: [CGFloat], gap: CGFloat) -> CGFloat {
    widths.reduce(CGFloat(max(widths.count - 1, .zero)) * gap, +)
  }

  // Each card's start, the first at `start` and each next a gap after the one before.
  private static func run(_ widths: [CGFloat], from start: CGFloat, gap: CGFloat) -> [CGFloat] {
    var next = start
    return widths.map { card in
      defer { next += card + gap }
      return next
    }
  }

  // How far the cards moved in all.
  private static func moved(_ starts: [CGFloat], from centred: [CGFloat]) -> CGFloat {
    zip(starts, centred)
      .map { abs($0 - $1) }
      .reduce(.zero, +)
  }
}
