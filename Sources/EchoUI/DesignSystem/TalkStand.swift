import SwiftUI

/// Where a talk's three pieces stand in the keys row's place, and the row's card each comes out of, so the glass of
/// that card is what moves there (``TalkCard``): the ✕, a circle at the start, out of the left card; the meter, over
/// the room between, out of the keys'; and the two keys that type the words, side by side at the end, out of the
/// tools'. They stand over the cards, on the lower of two lines, or, where the row's own line is to hold the words
/// too (``TalkLine``) and has the width, across more of it, in its middle. A fold down through the row lies under the
/// meter or the words, never under a key. Pure.
struct TalkStand: Equatable {
  /// Where each of the row's cards stands, those it has.
  let cards: [KeyRowGlassID: CGRect]
  /// Where each piece stands, by the card it comes out of.
  let pieces: [KeyRowGlassID: CGRect]
  /// Whether the row's own line holds the words.
  let holdsWords: Bool
  /// How far they reach across the row together.
  let span: ClosedRange<CGFloat>

  /// Finds where they stand.
  ///
  /// - Parameters:
  ///   - row: The keys row's layout.
  ///   - width: The row's width.
  ///   - fold: The span a fold takes of the row's width, or nil for none.
  ///   - wordsElsewhere: Whether the pad under the picture holds the words, or a card over the row does.
  ///   - words: How large the words are.
  init(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?,
    wordsElsewhere: Bool = false,
    words: TalkSize = .standard
  ) {
    let line = KeyRowFit.height(key: row.key)
    let foot = row.height - line
    // None across where there is no room, as in a window that has no size yet.
    func piece(from start: CGFloat, to end: CGFloat, top: CGFloat = foot) -> CGRect {
      CGRect(x: start, y: top, width: max(end - start, .zero), height: line)
    }

    let least = TalkLayout.grown(TalkLayout.line(TalkLayout.leastLine, for: words), key: row.key)
    holdsWords = !wordsElsewhere && width >= least
    span = Self.span(row, in: width, fold: fold, words: holdsWords ? words : nil)
    let discardEnd = span.lowerBound + line
    let typeStart = span.upperBound - KeyRowFit.card(2, cell: row.key)
    pieces = [
      .left: piece(from: span.lowerBound, to: discardEnd),
      .middle: piece(from: discardEnd + KeyRowLayout.cardGap, to: typeStart - KeyRowLayout.cardGap),
      .right: piece(from: typeStart, to: span.upperBound),
    ]

    var cards: [KeyRowGlassID: CGRect] = [:]
    if row.scrolls || row.stacked {
      let left = row.left.isEmpty ? .zero : KeyRowFit.card(row.left.count, cell: row.leftCell)
      let right = width - (row.right.isEmpty ? .zero : KeyRowFit.card(row.right.count, cell: row.toolCell))
      cards[.left] = row.left.isEmpty ? nil : piece(from: .zero, to: left)
      cards[.right] = row.right.isEmpty ? nil : piece(from: right, to: width)
      if row.stacked {
        cards[.middle] = piece(from: .zero, to: width, top: .zero)
      } else {
        let start = row.left.isEmpty ? .zero : left + KeyRowLayout.cardGap
        cards[.middle] = piece(from: start, to: row.right.isEmpty ? width : right - KeyRowLayout.cardGap)
      }
    } else {
      let held = [
        (KeyRowGlassID.left, !row.left.isEmpty), (.middle, row.middleCells > .zero), (.right, !row.right.isEmpty),
      ]
      let there = held.filter(\.1)
      for ((id, _), span) in zip(there, KeyRowParting.cards(row, in: width, fold: fold)) {
        cards[id] = piece(from: span.lowerBound, to: span.upperBound)
      }
    }
    self.cards = cards
  }

  // How far the pieces reach across the row: over its cards, or as far to their start as a row of few keys needs; with
  // the words, over its middle; `words` is nil where the row doesn't hold them.
  private static func span(
    _ row: KeyRowFit.Layout,
    in width: CGFloat,
    fold: ClosedRange<CGFloat>?,
    words: TalkSize?
  ) -> ClosedRange<CGFloat> {
    let cards = KeyRowParting.span(row, in: width, fold: fold)
    guard let words else {
      let least = TalkLayout.grown(TalkLayout.leastRow, key: row.key)
      return max(min(cards.lowerBound, cards.upperBound - least), .zero)...cards.upperBound
    }
    let across = max(
      cards.upperBound - cards.lowerBound,
      min(width, TalkLayout.grown(TalkLayout.line(TalkLayout.mostLine, for: words), key: row.key))
    )
    return ((width - across) / 2)...((width + across) / 2)
  }

  /// Where a piece stands from the corner of the card it comes out of.
  ///
  /// - Parameter card: The card.
  /// - Returns: The place, or nil where the row has no such card.
  func place(_ card: KeyRowGlassID) -> CGRect? {
    guard let from = cards[card], let piece = pieces[card] else {
      return nil
    }
    return piece.offsetBy(dx: -from.minX, dy: -from.minY)
  }

  /// How far a piece starts from its place to ride on its card's glass as that moves: the ✕ with the glass's start, the
  /// keys that type with its end, each at its edge all the way, and the meter with its middle.
  ///
  /// - Parameter card: The card.
  /// - Returns: The way from the piece to the card, none where the row has no such card.
  func way(_ card: KeyRowGlassID) -> CGSize {
    guard let from = cards[card], let piece = pieces[card] else {
      return .zero
    }
    let across =
      switch card {
      case .left: from.minX - piece.minX
      case .middle: from.midX - piece.midX
      case .right: from.maxX - piece.maxX
      }
    return CGSize(width: across, height: from.minY - piece.minY)
  }

  /// The pieces with no card to come out of, as where the person took every tool off the row.
  var alone: [KeyRowGlassID] {
    [.left, .middle, .right].filter { cards[$0] == nil }
  }
}
