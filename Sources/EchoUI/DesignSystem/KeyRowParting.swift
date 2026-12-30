import SwiftUI

/// Where the keys row's cards stand along their one line: together and centred, or, where a fold runs down through the
/// row and a card would lie on it, parted at the gap between two cards that moves them least, so no key sits on the
/// crease: the longer side ends at the fold, and the shorter, where it has the room, stands as far in from its own end
/// of the row, so the two ends match and its keys are under that hand's thumb. The typed text's strip over the row, the
/// panel of the Mac's commands and the watching bar in its place stand by the same cards. A row no gap of which clears
/// the fold, as one whose middle card takes the whole width, stays centred. Pure.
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
    let parted = counts.compactMap { count -> (count: Int, starts: [CGFloat])? in
      let before = span(Array(widths.prefix(count)), gap: gap)
      let after = span(Array(widths.dropFirst(count)), gap: gap)
      guard before <= fold.lowerBound, after <= width - fold.upperBound else {
        return nil
      }
      let starts =
        run(Array(widths.prefix(count)), from: fold.lowerBound - before, gap: gap)
        + run(Array(widths.dropFirst(count)), from: fold.upperBound, gap: gap)
      return (count, starts)
    }
    // Of two that move the cards alike, as with one round key at each end, the one with more of them before the fold.
    let least = parted.reversed()
      .min { one, other in
        let near = moved(one.starts, from: centred)
        let far = moved(other.starts, from: centred)
        return near.rounded() < far.rounded()
      }
    guard let least else {
      return centred
    }
    return evened(least.starts, widths: widths, before: least.count, in: width)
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

  /// The room the panel of the Mac's commands has across the row: the whole row, or with a fold down through it, the
  /// side of the fold the keys' card stands on, whose ⌘ opens it, or most of that card where larger text leaves it no
  /// room beside the fold.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The span.
  static func panel(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> ClosedRange<CGFloat> {
    guard let fold else {
      return .zero...width
    }
    let keys = keysCard(row, in: width, fold: fold)
    let isBefore = fold.lowerBound - keys.lowerBound >= keys.upperBound - fold.upperBound
    return isBefore ? .zero...fold.lowerBound : fold.upperBound...width
  }

  /// Where the typed text's strip stands over the row: across its cards, or with a fold down through the row, across
  /// what of them is on the keys' side of it (``panel(_:in:fold:)``), so its field never lies on the crease; all that
  /// side where the cards there leave it less than ``TypingRowLayout/leastBesideFold``.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The span.
  static func strip(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> ClosedRange<CGFloat> {
    let cards = span(row, in: width, fold: fold)
    guard fold != nil else {
      return cards
    }
    let side = panel(row, in: width, fold: fold)
    let over = cards.clamped(to: side)
    return over.upperBound - over.lowerBound < TypingRowLayout.leastBesideFold ? side : over
  }

  /// Where the card of the Mac's windows stands over the row: across the pad it covers, or with none across the row's
  /// cards; past a fold down through the row, where a tip does, so none of it lies on the crease.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  ///   - pad: Where the trackpad stands, in the row's space; nil for none.
  /// - Returns: The span.
  static func windows(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?,
    pad: CGRect?
  ) -> ClosedRange<CGFloat> {
    guard fold == nil else {
      return tip(row, in: width, fold: fold)
    }
    return pad.map { $0.minX...$0.maxX } ?? span(row, in: width, fold: nil)
  }

  /// Where a tip over the row stands, at the end of it: from the row's room's start, or past a fold down through the
  /// row, to its last card's end.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The span; the whole room, or all of it past the fold, where that is narrower than a tip.
  static func tip(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> ClosedRange<CGFloat> {
    let start = fold?.upperBound ?? .zero
    let end = span(row, in: width, fold: fold).upperBound
    return end - start < TypingRowLayout.leastBesideFold ? start...width : start...end
  }

  /// Where the room between a fold and the row's cards past it ends, a gap before the first of them, where the keys'
  /// card stands before the fold: a card in the row's line has that room.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The end, or nil where the cards don't part so.
  static func laneEnd(_ row: KeyRowFit.Layout, in width: CGFloat, fold: ClosedRange<CGFloat>?) -> CGFloat? {
    let parted = cards(row, in: width, fold: fold)
    guard let fold, parted != cards(row, in: width, fold: nil),
      keysCard(row, in: width, fold: fold).upperBound <= fold.lowerBound
    else {
      return nil
    }
    return
      parted
      .first { $0.lowerBound >= fold.upperBound }
      .map { $0.lowerBound - KeyRowLayout.cardGap }
  }

  /// Where the watching bar stands in the row's place: Actions where the row's first card starts, and Take Control
  /// over the rest of the row; or, where the cards part at a fold, over the one card it opens into
  /// (``KeyRowFit/Layout/widest``), so neither lies on the crease; before the fold, where a crossed row can't part.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  ///   - actions: How wide Actions is.
  /// - Returns: The span of the two together, and the gap between them.
  static func watching(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?,
    actions: CGFloat
  ) -> (span: ClosedRange<CGFloat>, gap: CGFloat) {
    let cards = cards(row, in: width, fold: fold)
    let opens = cards.dropFirst(row.left.isEmpty ? 0 : 1).first
    guard cards != self.cards(row, in: width, fold: nil), let opens else {
      let whole = span(row, in: width, fold: nil)
      guard let fold, whole.lowerBound < fold.upperBound, whole.upperBound > fold.lowerBound else {
        return (whole, KeyRowLayout.cardGap)
      }
      return (min(whole.lowerBound, fold.lowerBound)...fold.lowerBound, KeyRowLayout.cardGap)
    }
    guard !row.left.isEmpty, let first = cards.first else {
      return (opens, KeyRowLayout.cardGap)
    }
    return (first.lowerBound...opens.upperBound, opens.lowerBound - first.lowerBound - actions)
  }

  // The keys' card, after the left one where that has a key; all the row where that is one stretch.
  private static func keysCard(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>
  ) -> ClosedRange<CGFloat> {
    let cards = cards(row, in: width, fold: fold)
    return cards.dropFirst(row.left.isEmpty ? 0 : 1).first ?? cards.first ?? .zero...width
  }

  // Cards parted at a fold with the shorter side moved out from it, where it has the room, until the row ends as far in
  // from both its ends.
  private static func evened(
    _ starts: [CGFloat],
    widths: [CGFloat],
    before count: Int,
    in width: CGFloat
  ) -> [CGFloat] {
    guard count > .zero, count < starts.count, let first = starts.first, let last = starts.last, let end = widths.last
    else {
      return starts
    }
    let before = starts[count - 1] + widths[count - 1] - first
    let after = last + end - starts[count]
    let out = width - last - end - first
    return starts.enumerated()
      .map { index, start in
        if index < count {
          return before < after ? start + min(out, .zero) : start
        }
        return before < after ? start : start + max(out, .zero)
      }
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
