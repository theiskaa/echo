import SwiftUI
import Testing

@testable import EchoUI

@Suite("Where the keys row's cards stand at a fold")
struct KeyRowPartingTests {
  // A row 900 points wide: a lone key, the keys' card and the tools' card, 8 points apart, 448 points across.
  private let widths: [CGFloat] = [48, 300, 84]

  @Test("with no fold the cards stand together, centred")
  func centred() {
    let starts = KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: nil)
    #expect(starts == [226, 282, 590])
  }

  @Test("a fold down the middle parts the cards at the gap that moves them least, none of them on it")
  func parted() {
    let starts = KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 430...470)
    #expect(starts == [74, 130, 470])
    #expect(starts[1] + widths[1] == 430)
  }

  @Test("a fold that falls in the gap between two cards, or outside them all, moves nothing")
  func clear() {
    let centred = KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: nil)
    #expect(KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 583...589) == centred)
    #expect(KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 100...140) == centred)
  }

  @Test("a fold near the row's start leaves every card past it, and one near its end every card before it")
  func oneSide() {
    #expect(KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 200...240) == [240, 296, 604])
    #expect(KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 660...700) == [212, 268, 576])
  }

  @Test("a fold through the row's first card may leave that card alone before it, where that moves the cards less")
  func loneCard() {
    #expect(KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 220...260) == [172, 260, 568])
  }

  @Test("a row no gap of which clears the fold stays centred")
  func noRoom() {
    let whole: [CGFloat] = [48, 700, 84]
    let centred = KeyRowParting.starts(widths: whole, in: 856, gap: 8, fold: nil)
    #expect(KeyRowParting.starts(widths: whole, in: 856, gap: 8, fold: 408...448) == centred)
  }

  @Test("a scrolling row, or one on two lines, is one stretch as wide as the row")
  func whole() {
    let row = Self.row(width: 300)
    #expect(row.scrolls)
    #expect(KeyRowParting.cards(row, in: 300, fold: 130...170) == [0...300])
  }

  @Test("the typed text's strip stands from the first parted card's leading edge to the last's trailing edge")
  func spanParted() throws {
    let row = Self.row(width: 859)
    let cards = KeyRowParting.cards(row, in: 859, fold: 447...487)
    #expect(cards.count == 3)
    #expect(!cards.contains { $0.overlaps(448...486) })
    let span = KeyRowParting.span(row, in: 859, fold: 447...487)
    #expect(span.lowerBound == cards.first?.lowerBound)
    #expect(span.upperBound == cards.last?.upperBound)
  }

  @Test("parted, Actions stands where it does on the row and Take Control over the card it opens into, off the fold")
  func watchingParted() {
    let row = Self.row(width: 859)
    let actions = KeyRowFit.height(key: KeyRowLayout.key)
    // The fold past the row's middle, and before it, as on a Duo turned the other way.
    for fold: ClosedRange<CGFloat> in [447...487, 363...403] {
      let cards = KeyRowParting.cards(row, in: 859, fold: fold)
      let stand = KeyRowParting.watching(row, in: 859, fold: fold, actions: actions)
      #expect(stand.span.lowerBound == cards[0].lowerBound)
      #expect(abs(stand.span.lowerBound + actions + stand.gap - cards[1].lowerBound) < 0.01)
      #expect(stand.span.upperBound == cards[1].upperBound)
    }
  }

  @Test("parted with no card on the left, as where Actions is among the person's keys, it stands over the keys' card")
  func watchingWithNoLeftCard() {
    var row = Self.row(width: 859)
    row.left = []
    let cards = KeyRowParting.cards(row, in: 859, fold: 447...487)
    #expect(KeyRowParting.watching(row, in: 859, fold: 447...487, actions: 48).span == cards[0])
  }

  @Test("with no fold through the cards the watching bar stands across them all, a gap apart")
  func watchingWhole() {
    let row = Self.row(width: 859)
    let stand = KeyRowParting.watching(row, in: 859, fold: nil, actions: 48)
    #expect(stand.span == KeyRowParting.span(row, in: 859, fold: nil))
    #expect(stand.gap == KeyRowLayout.cardGap)
    #expect(KeyRowParting.watching(row, in: 859, fold: 20...60, actions: 48).span == stand.span)
  }

  // The usual row, Actions alone on the left.
  private static func row(width: CGFloat) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width,
      key: KeyRowLayout.key,
      left: [.palette],
      middle: PreviewStates.keyRow.middle,
      right: PreviewStates.keyRow.right,
      shortcuts: PreviewStates.keyRow.shortcuts
    )
  }

  @Test("only a fold between the row's two ends runs down through it, not one across it or beside it")
  func foldThroughTheRow() {
    let down = CGRect(x: 430, y: -500, width: 40, height: 700)
    let across = CGRect(x: 0, y: -300, width: 900, height: 40)
    let outside = CGRect(x: -60, y: -500, width: 40, height: 700)
    #expect(KeyRowParting.fold([across, outside, down], width: 900) == 430...470)
    #expect(KeyRowParting.fold([across, outside], width: 900) == nil)
    #expect(KeyRowParting.fold([], width: 900) == nil)
  }
}
