import CoreGraphics
import Testing

@testable import EchoUI

extension KeyRowFitTests {
  // The rail's room for its keys on a sideways iPhone 18 Pro, under its ways out, the Mac's name and the way to point.
  private static let sidewaysPhone: CGFloat = 246

  // The room the keys' card's lines take inside the rail's `height`, the tools' card under them.
  private func linesRoom(_ height: CGFloat, key: CGFloat = KeyRowLayout.key) -> CGFloat {
    height - (KeyRowFit.key(key) + KeyRowLayout.padding * 2 + RailLayout.spacing) - KeyRowLayout.padding * 2
  }

  // The least height a rail of a scrolling line and More's over the tools' card takes, each line a row's cell.
  private func leastRail(key: CGFloat) -> CGFloat {
    KeyRowFit.key(key) + KeyRowLayout.padding * 4 + RailLayout.spacing + KeyRowFit.cell(key) * 2
  }

  @Test("on a sideways phone the rail's seven keys and More stand whole, each line 38 points, the room shared")
  func railOnASidewaysPhone() {
    let fit = KeyRowFit.rail(height: Self.sidewaysPhone, key: KeyRowLayout.key, lines: 4, pinned: true, tools: true)
    #expect(fit == RailLines(line: 38))
    #expect(fit.line * 5 == linesRoom(Self.sidewaysPhone))
  }

  @Test("where the rail has room, its lines stand a key's height each")
  func railWithRoom() {
    let fit = KeyRowFit.rail(height: 600, key: KeyRowLayout.key, lines: 4, pinned: true, tools: true)
    #expect(fit == RailLines(line: KeyRowLayout.key))
  }

  @Test("where a row's cell each is too much, three of four lines scroll over More's, the room shared among the four")
  func railScrollsWholeLines() {
    let fit = KeyRowFit.rail(height: 200, key: KeyRowLayout.key, lines: 4, pinned: true, tools: true)
    #expect(fit == RailLines(line: linesRoom(200) / 4, shown: 3))
    #expect(fit.line == KeyRowLayout.cell)
  }

  @Test(
    "with room for a scrolling line and More's at a row's cell, they stand so; with less they share it, never cut",
    arguments: [KeyRowLayout.key, KeyRowLayout.keyMost]
  )
  func railAtItsLeast(key: CGFloat) {
    let least = leastRail(key: key)
    let above = KeyRowFit.rail(height: least + 0.5, key: key, lines: 4, pinned: true, tools: true)
    #expect(above.shown == 1)
    #expect(above.line >= KeyRowFit.cell(key))
    #expect(above.line * 2 <= linesRoom(least + 0.5, key: key))
    let below = KeyRowFit.rail(height: least - 0.5, key: key, lines: 4, pinned: true, tools: true)
    #expect(below.shown == 1)
    #expect(below.line < KeyRowFit.cell(key))
    #expect(abs(below.line * 2 - linesRoom(least - 0.5, key: key)) < 1e-9)
  }

  @Test(
    "at every rail height and text size the lines that show stand whole in the room, shorter than a cell only to fit",
    arguments: [KeyRowLayout.key, KeyRowLayout.keyMost]
  )
  func railNeverCuts(key: CGFloat) {
    for height in stride(from: CGFloat(100), through: 700, by: 1) {
      for lines in 1...6 {
        let fit = KeyRowFit.rail(height: height, key: key, lines: lines, pinned: true, tools: true)
        let showing = CGFloat((fit.shown ?? lines) + 1)
        let room = linesRoom(height, key: key)
        #expect(fit.line <= KeyRowFit.key(key))
        #expect(fit.shown.map { $0 >= 1 && $0 < lines } ?? true)
        #expect(fit.line * showing <= room + 1e-9)
        #expect(fit.line >= KeyRowFit.cell(key) || KeyRowFit.cell(key) * showing > room)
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
