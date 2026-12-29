import SwiftUI

extension KeyRowFit {
  /// The row's layout with a fold down through it: as with none, but where its cards would lie on the fold and can't
  /// part there (``KeyRowParting``), its cells narrow until they can, never under their least
  /// (``KeyRowLayout/cellLeast``).
  ///
  /// - Parameters:
  ///   - width: The row's width.
  ///   - scaled: A key's height, as scaled, no taller than ``mostKey(_:width:cards:clear:)``.
  ///   - cards: The row's keys, card by card.
  ///   - stacks: Whether the row may take two lines.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The layout.
  static func layout(
    width: CGFloat,
    key scaled: CGFloat,
    cards: KeyRowCards,
    stacks: Bool = false,
    clear fold: ClosedRange<CGFloat>?
  ) -> Layout {
    let usual = layout(width: width, key: scaled, cards: cards, stacks: stacks)
    guard let fold else {
      return usual
    }
    return parting(usual, in: width, clear: fold) ?? usual
  }

  /// The tallest a key stands with a fold down through the row: as scaled, or as much less as lets the row's cards part
  /// at the fold with their cells at their least, so at larger text no key lies on the crease.
  ///
  /// - Parameters:
  ///   - scaled: A key's height, as scaled.
  ///   - width: The row's width.
  ///   - cards: The row's keys, card by card.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  /// - Returns: The height; as scaled with no fold, and where even keys of the usual size leave a card on it.
  static func mostKey(
    _ scaled: CGFloat,
    width: CGFloat,
    cards: KeyRowCards,
    clear fold: ClosedRange<CGFloat>?
  ) -> CGFloat {
    guard let fold else {
      return scaled
    }
    let full = key(scaled)
    let heights = [full] + stride(from: full.rounded(.down), through: KeyRowLayout.key, by: -1)
    let clears = heights.first { height in
      parting(layout(width: width, key: height, cards: cards), in: width, clear: fold) != nil
    }
    return clears ?? scaled
  }

  // The row with none of its cards on the fold, its side cards' extra width given up where only that lets them part
  // there; nil where they can't.
  private static func parting(_ row: Layout, in width: CGFloat, clear fold: ClosedRange<CGFloat>) -> Layout? {
    var snug = row
    snug.toolExtra = .zero
    return narrowed(row, in: width, clear: fold) ?? narrowed(snug, in: width, clear: fold)
  }

  // The row with its cells as wide as lets its cards part at the fold; nil where they can't.
  private static func narrowed(_ row: Layout, in width: CGFloat, clear fold: ClosedRange<CGFloat>) -> Layout? {
    guard !row.scrolls, !row.stacked else {
      return nil
    }
    let stand = KeyRowParting.cards(row, in: width, fold: fold)
    guard stand.contains(where: { $0.lowerBound < fold.upperBound && $0.upperBound > fold.lowerBound }) else {
      return row
    }
    let cells = (1..<max(row.cardWidths.count, 1))
      .map { count in
        min(
          cell(row, cards: 0..<count, in: fold.lowerBound),
          cell(row, cards: count..<row.cardWidths.count, in: width - fold.upperBound)
        )
      }
    guard let widest = cells.max(), widest >= row.key * KeyRowLayout.cellLeast / KeyRowLayout.key else {
      return nil
    }
    var narrowed = row
    narrowed.cell = min(row.cell, widest)
    return narrowed
  }

  // The widest cell with which some of a row's cards stand in `room`, a gap apart: their width grows evenly with it.
  private static func cell(_ row: Layout, cards: Range<Int>, in room: CGFloat) -> CGFloat {
    func across(_ cell: CGFloat) -> CGFloat {
      var row = row
      row.cell = cell
      return row.cardWidths[cards].reduce(CGFloat(cards.count - 1) * KeyRowLayout.cardGap, +)
    }
    let still = across(.zero)
    let each = across(1) - still
    guard each > .zero else {
      return still <= room ? .infinity : .zero
    }
    // A hair less, so the cards end by the fold whatever the last bit of the division says.
    return (room - still) / each - 0.001
  }
}
