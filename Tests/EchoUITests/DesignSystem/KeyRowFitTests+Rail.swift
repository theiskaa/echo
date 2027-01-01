import CoreGraphics
import Testing

@testable import EchoUI

extension KeyRowFitTests {
  // The keys' rail's room for its card on a sideways iPhone 18 Pro, under the way back.
  private static let sidewaysPhone: CGFloat = 330
  // The same on an iPhone 18 Pro Max, which an eighth key would fit.
  private static let largePhone: CGFloat = 368

  // The room a card's lines take inside the rail's `height`.
  private func linesRoom(_ height: CGFloat) -> CGFloat {
    height - KeyRowLayout.padding * 2
  }

  @Test("on a sideways phone the rail's seven keys stand whole, a key's 44 points each")
  func railOnASidewaysPhone() {
    let fit = KeyRowFit.rail(height: Self.sidewaysPhone, key: KeyRowLayout.key, lines: 7)
    #expect(fit == RailLines(line: KeyRowLayout.key))
    #expect(fit.line * 7 <= linesRoom(Self.sidewaysPhone))
  }

  @Test("an eighth key shares the sideways phone's room with the seven, none of them scrolling")
  func railSharesItsRoom() {
    let fit = KeyRowFit.rail(height: Self.sidewaysPhone, key: KeyRowLayout.key, lines: 8)
    #expect(fit == RailLines(line: linesRoom(Self.sidewaysPhone) / 8))
    #expect(fit.line >= KeyRowLayout.cell)
  }

  @Test("where a row's cell each is too much, the lines scroll, as many whole as the room holds, sharing it")
  func railScrollsWholeLines() {
    let fit = KeyRowFit.rail(height: 200, key: KeyRowLayout.key, lines: 7)
    #expect(fit == RailLines(line: linesRoom(200) / 5, shown: 5))
    #expect(fit.line >= KeyRowLayout.cell)
  }

  @Test(
    "at every rail height and text size the lines that show stand whole in the room, shorter than a cell only to fit",
    arguments: [KeyRowLayout.key, KeyRowLayout.keyMost]
  )
  func railNeverCuts(key: CGFloat) {
    for height in stride(from: CGFloat(20), through: 700, by: 1) {
      for lines in 1...9 {
        let fit = KeyRowFit.rail(height: height, key: key, lines: lines)
        let showing = CGFloat(fit.shown ?? lines)
        let room = linesRoom(height)
        #expect(fit.line <= KeyRowFit.key(key))
        #expect(fit.shown.map { $0 >= 1 && $0 < lines } ?? true)
        #expect(fit.line * showing <= room + 1e-9)
        #expect(fit.line >= KeyRowFit.cell(key) || KeyRowFit.cell(key) * showing > room)
      }
    }
  }

  @Test("where a key more would fit under the last one the tools still end with it, if their own rail has the room")
  func toolsEndWithTheLastKey() {
    let key = KeyRowLayout.key
    let under = linesRoom(Self.largePhone) - key * 7
    let rise = { KeyRowFit.toolsRise(height: Self.largePhone, key: key, lines: 7, spare: $0) }
    #expect(under > key)
    #expect(rise(under) == under)
    #expect(rise(under - 1) == under - key)
  }

  @Test("the tools stand level with the keys, never over their own room, and at the foot where the keys end there too")
  func toolsLevelWithTheKeys() {
    let key = KeyRowLayout.key
    let left = linesRoom(Self.sidewaysPhone) - key * 7
    let rise = { KeyRowFit.toolsRise(height: Self.sidewaysPhone, key: key, lines: $0, spare: $1) }
    #expect(left > 0)
    #expect(rise(7, 100) == left)
    #expect(rise(3, 100) == left)
    #expect(rise(7, 5) == 5)
    #expect(rise(8, 100) == 0)
  }

  @Test("the tools' lines stand a key's height each where the rail has the room, and share it where it has less")
  func toolsShareTheirRoom() {
    #expect(KeyRowFit.tools(height: 240, key: KeyRowLayout.key, lines: 4) == KeyRowLayout.key)
    #expect(KeyRowFit.tools(height: 164, key: KeyRowLayout.key, lines: 4) == 40)
    #expect(KeyRowFit.tools(height: 190, key: KeyRowLayout.keyMost, lines: 4) == linesRoom(190) / 4)
    #expect(KeyRowFit.tools(height: 0, key: KeyRowLayout.key, lines: 0) == 0)
  }

  @Test("the marks at a side keep 8 points between them at every text size, however short their lines")
  func marksKeepApart() {
    let whole = KeyRowLayout.glyphBox / KeyRowLayout.key
    for key in [KeyRowLayout.key, KeyRowLayout.keyMost] {
      #expect(KeyRowFit.marks(key: key, line: key) == 1)
      for line in stride(from: KeyRowLayout.cellLeast, through: key, by: 0.5) {
        #expect(line - key * whole * KeyRowFit.marks(key: key, line: line) >= 7.999)
      }
    }
  }

  @Test("a key's highlight and word keep a key's size where the line is shorter but still holds it, else the line's")
  func highlightOnAShortLine() {
    #expect(KeyRowFit.highlight(key: KeyRowLayout.key, line: 38) == KeyRowLayout.highlight)
    #expect(KeyRowFit.highlight(key: KeyRowLayout.key, line: KeyRowLayout.key) == KeyRowLayout.highlight)
    #expect(KeyRowFit.highlight(key: KeyRowLayout.keyMost, line: 38) == KeyRowFit.highlight(key: 38))
  }
}
