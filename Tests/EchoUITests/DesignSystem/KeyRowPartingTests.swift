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

  @Test("a fold down the middle parts the cards at the gap that moves them least, as far in from both the row's ends")
  func parted() {
    let starts = KeyRowParting.starts(widths: widths, in: 900, gap: 8, fold: 430...470)
    #expect(starts == [74, 130, 742])
    #expect(starts[1] + widths[1] == 430)
    #expect(starts[2] + widths[2] == 900 - starts[0])
  }

  @Test("parted, the panel of commands and the typed text's strip stand on the keys' side of the fold")
  func keysSide() {
    let row = Self.row(width: 935)
    let fold: ClosedRange<CGFloat> = 447.5...487.5
    let cards = KeyRowParting.cards(row, in: 935, fold: fold)
    #expect(KeyRowParting.panel(row, in: 935, fold: fold) == 0...447.5)
    #expect(KeyRowParting.strip(row, in: 935, fold: fold) == cards[0].lowerBound...cards[1].upperBound)
    #expect(KeyRowParting.panel(row, in: 935, fold: nil) == 0...935)
    #expect(KeyRowParting.strip(row, in: 935, fold: nil) == KeyRowParting.span(row, in: 935, fold: nil))
  }

  @Test("where the row can't part, the panel and the strip still stand on one side of the fold")
  func besideAFoldAnyway() {
    let fold: ClosedRange<CGFloat> = 447.5...487.5
    let large = Self.row(width: 935, key: 64)
    #expect(KeyRowParting.cards(large, in: 935, fold: fold) == KeyRowParting.cards(large, in: 935, fold: nil))
    #expect(KeyRowParting.panel(large, in: 935, fold: fold) == 0...447.5)
    #expect(KeyRowParting.strip(large, in: 935, fold: fold).upperBound == 447.5)
    #expect(KeyRowParting.laneEnd(large, in: 935, fold: fold) == nil)
  }

  @Test("at every text size the usual row clears a Duo's fold, its cells no narrower than their least")
  func everySize() {
    let fold: ClosedRange<CGFloat> = 447.5...487.5
    let cards = PreviewStates.watchingBar.cards
    for scaled in stride(from: KeyRowLayout.key, through: KeyRowLayout.keyMost, by: 2) {
      let key = KeyRowFit.mostKey(scaled, width: 935, cards: cards, clear: fold)
      let row = KeyRowFit.layout(width: 935, key: key, cards: cards, stacks: true, clear: fold)
      let stand = KeyRowParting.cards(row, in: 935, fold: fold)
      #expect(!stand.contains { $0.lowerBound < 487.4 && $0.upperBound > 447.6 })
      #expect(row.cell >= row.key * KeyRowLayout.cellLeast / KeyRowLayout.key - 0.01)
      #expect(row.key >= min(scaled, 55))
    }
  }

  @Test("with no fold, and with one the row clears, its keys and cells are as they are")
  func untouched() {
    let cards = PreviewStates.watchingBar.cards
    let usual = KeyRowFit.layout(width: 935, key: KeyRowLayout.key, cards: cards)
    #expect(KeyRowFit.layout(width: 935, key: KeyRowLayout.key, cards: cards, clear: nil) == usual)
    #expect(KeyRowFit.layout(width: 935, key: KeyRowLayout.key, cards: cards, clear: 447.5...487.5) == usual)
    #expect(KeyRowFit.mostKey(64, width: 935, cards: cards, clear: nil) == 64)
    #expect(KeyRowFit.mostKey(48, width: 935, cards: cards, clear: 447.5...487.5) == 48)
  }

  @Test("with the keys' card past the fold, though no wider than the left one, the panel and the strip stand past it")
  func keysPastTheFold() {
    var row = Self.row(width: 935)
    row.left = [.palette, .palette, .palette]
    row.middle = Array(row.middle.prefix(2))
    row.shortcuts = []
    let fold: ClosedRange<CGFloat> = 447.5...487.5
    let cards = KeyRowParting.cards(row, in: 935, fold: fold)
    #expect(cards[1].lowerBound >= 487.5)
    #expect(KeyRowParting.panel(row, in: 935, fold: fold) == 487.5...935)
    #expect(KeyRowParting.strip(row, in: 935, fold: fold) == 487.5...935)
    #expect(KeyRowParting.laneEnd(row, in: 935, fold: fold) == nil)
  }

  @Test("the shorter side before a fold moves out as far in as the longer after it ends, and never the longer")
  func evenedBefore() {
    let starts = KeyRowParting.starts(widths: [48, 300, 84], in: 900, gap: 8, fold: 300...340)
    #expect(starts == [168, 340, 648])
  }

  @Test("parted, a card in the row's line has the room from the fold to a gap before the tools")
  func laneEnd() {
    let row = Self.row(width: 935)
    let fold: ClosedRange<CGFloat> = 447.5...487.5
    let tools = KeyRowParting.cards(row, in: 935, fold: fold)[2]
    #expect(KeyRowParting.laneEnd(row, in: 935, fold: fold) == tools.lowerBound - KeyRowLayout.cardGap)
    #expect(KeyRowParting.laneEnd(row, in: 935, fold: nil) == nil)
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

  @Test("the row spans from the first parted card's leading edge to the last's trailing edge")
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

  @Test("where two partings move the cards alike, as with one round key at each end, the keys stay before the fold")
  func tieKeepsBefore() {
    let starts = KeyRowParting.starts(widths: [48, 300, 48], in: 935, gap: 6, fold: 447.5...487.5)
    #expect(starts[1] + 300 <= 447.5)
    #expect(starts[2] >= 487.5)
  }

  @Test("the watching bar stands before a fold whose row can't part there")
  func watchingUnparted() {
    let key = KeyRowLayout.keyMost
    let row = KeyRowFit.layout(width: 935, key: key, cards: PreviewStates.watchingBar.cards)
    let stand = KeyRowParting.watching(row, in: 935, fold: 447.5...487.5, actions: 68)
    #expect(stand.span.upperBound == 447.5)
    #expect(stand.span.lowerBound < 447.5)
  }

  @Test("a tip over the row ends where the row's last card does, and starts past a fold")
  func tipOverRow() {
    let row = KeyRowFit.layout(width: 935, key: KeyRowLayout.key, cards: PreviewStates.watchingBar.cards)
    let folded = KeyRowParting.span(row, in: 935, fold: 447.5...487.5)
    let flat = KeyRowParting.span(row, in: 935, fold: nil)
    #expect(KeyRowParting.tip(row, in: 935, fold: 447.5...487.5) == 487.5...folded.upperBound)
    #expect(KeyRowParting.tip(row, in: 935, fold: nil) == 0...flat.upperBound)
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
  private static func row(width: CGFloat, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width,
      key: key,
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
