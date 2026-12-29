import EchoFront
import SwiftUI
import Testing

@testable import EchoUI

@Suite("Where a talk stands in the keys row's place")
struct TalkStandTests {
  private func row(_ width: CGFloat, hardware: Bool = false) -> KeyRowFit.Layout {
    let cards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: hardware)
    return KeyRowFit.layout(width: width, key: KeyRowLayout.key, cards: cards)
  }

  @Test("the pieces take the row's whole width, a gap apart, and the two that type are one key's width apart")
  func across() throws {
    for width: CGFloat in [320, 374, 450, 599] {
      let layout = row(width)
      let stand = TalkStand(layout, in: width, fold: nil)
      let discard = try #require(stand.pieces[.left])
      let meter = try #require(stand.pieces[.middle])
      let type = try #require(stand.pieces[.right])
      let span = KeyRowParting.span(layout, in: width, fold: nil)
      #expect(abs(discard.minX - span.lowerBound) < 0.001)
      #expect(abs(type.maxX - span.upperBound) < 0.001)
      #expect(discard.width == discard.height)
      #expect(abs(meter.minX - discard.maxX - KeyRowLayout.cardGap) < 0.001)
      #expect(abs(type.minX - meter.maxX - KeyRowLayout.cardGap) < 0.001)
      #expect(type.width == KeyRowFit.card(2, cell: layout.key))
      #expect(meter.width > type.width)
    }
  }

  @Test("each piece is told from its own card, where the row draws it, whether or not the keys all show")
  func fromCards() throws {
    for width: CGFloat in [374, 450, 820] {
      let layout = row(width)
      let stand = TalkStand(layout, in: width, fold: nil)
      #expect(stand.alone.isEmpty)
      let left = try #require(stand.cards[.left])
      let middle = try #require(stand.cards[.middle])
      let right = try #require(stand.cards[.right])
      #expect(abs(middle.minX - left.maxX - KeyRowLayout.cardGap) < 0.001)
      #expect(abs(right.minX - middle.maxX - KeyRowLayout.cardGap) < 0.001)
      let type = try #require(stand.pieces[.right])
      let place = try #require(stand.place(.right))
      #expect(abs(right.minX + place.minX - type.minX) < 0.001)
    }
  }

  @Test("a wide row's own line holds the words unless the pad does, in its middle and past the cards")
  func words() throws {
    for width: CGFloat in [600, 728, 935, 1164] {
      let layout = row(width)
      let stand = TalkStand(layout, in: width, fold: nil)
      #expect(stand.holdsWords)
      #expect(abs(stand.span.lowerBound + stand.span.upperBound - width) < 0.001)
      #expect(stand.span.upperBound - stand.span.lowerBound == min(width, TalkLayout.mostLine))
      let padded = TalkStand(layout, in: width, fold: nil, wordsElsewhere: true)
      #expect(!padded.holdsWords)
    }
    let narrow = TalkStand(row(599), in: 599, fold: nil)
    #expect(!narrow.holdsWords)
  }

  @Test("larger words need a row as much wider to hold as many of them, and smaller ones the same row")
  func wordSizes() {
    let largest = [899, 900, 1300].map { TalkStand(row($0), in: $0, fold: nil, words: .largest) }
    #expect(largest.map(\.holdsWords) == [false, true, true])
    #expect(largest[2].span.upperBound - largest[2].span.lowerBound == TalkLayout.mostLine * 1.5)
    let smallest = [599, 600].map { TalkStand(row($0), in: $0, fold: nil, words: .smallest) }
    #expect(smallest.map(\.holdsWords) == [false, true])
  }

  @Test("no key of a talk stands on a fold down the row's middle, with the words on the row or on the pad")
  func clearOfAFold() throws {
    let fold: ClosedRange<CGFloat> = 447.5...487.5
    for onPad in [false, true] {
      let stand = TalkStand(row(935), in: 935, fold: fold, wordsElsewhere: onPad)
      let discard = try #require(stand.pieces[.left])
      let type = try #require(stand.pieces[.right])
      #expect(discard.maxX <= fold.lowerBound && type.minX >= fold.upperBound)
    }
  }

  @Test("the ✕ and the keys that type stay at the edge of the glass that carries them, all the way")
  func rides() throws {
    for width: CGFloat in [374, 450, 728, 935] {
      let stand = TalkStand(row(width), in: width, fold: nil)
      for id in [KeyRowGlassID.left, .right] {
        let card = try #require(stand.cards[id])
        let piece = try #require(stand.pieces[id])
        let way = stand.way(id)
        for moved: CGFloat in [0, 0.3, 0.7, 1] {
          let glass = TalkGlass(place: stand.place(id), radius: 24, moved: moved)
            .stand(in: CGRect(origin: .zero, size: card.size))
            .offsetBy(dx: card.minX, dy: card.minY)
          let rides = piece.offsetBy(dx: way.width * (1 - moved), dy: way.height * (1 - moved))
          #expect(abs(id == .left ? glass.minX - rides.minX : glass.maxX - rides.maxX) < 0.001)
        }
      }
    }
  }

  @Test("with no room at all, as before a window has a size, no piece is less than nothing across")
  func noRoom() {
    for width in stride(from: CGFloat.zero, through: 200, by: 1) {
      for hardware in [false, true] {
        let stand = TalkStand(row(width, hardware: hardware), in: width, fold: nil)
        let widths = [stand.cards, stand.pieces].flatMap { $0.values.map(\.size.width) }
        #expect(widths.allSatisfy { $0 >= .zero })
      }
    }
  }
}
