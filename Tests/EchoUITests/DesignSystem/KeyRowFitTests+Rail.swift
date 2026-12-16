import CoreGraphics
import Testing

@testable import EchoUI

extension KeyRowFitTests {
  // The rail's room for its keys on a sideways iPhone 18 Pro, under its ways out, the Mac's name and the way to point.
  private static let sidewaysPhone: CGFloat = 246

  // The room the keys' card's lines take inside the rail's `height`, the tools' card under them.
  private func linesRoom(_ height: CGFloat, key: CGFloat = KeyRowLayout.key) -> CGFloat {
    height - (key + KeyRowLayout.padding * 2 + RailLayout.spacing) - KeyRowLayout.padding * 2
  }

  @Test("on a sideways phone the rail's seven keys and More stand whole, each line a little shorter than a key")
  func railOnASidewaysPhone() {
    let fit = KeyRowFit.rail(height: Self.sidewaysPhone, key: KeyRowLayout.key, lines: 4, pinned: true, tools: true)
    #expect(fit.shown == nil)
    #expect(fit.line < KeyRowLayout.key)
    #expect(fit.line >= KeyRowLayout.cell)
    #expect(fit.line * 5 <= linesRoom(Self.sidewaysPhone))
  }

  @Test("where the rail has room, its lines stand a key's height each")
  func railWithRoom() {
    let fit = KeyRowFit.rail(height: 600, key: KeyRowLayout.key, lines: 4, pinned: true, tools: true)
    #expect(fit == RailLines(line: KeyRowLayout.key))
  }

  @Test("where a row's cell each is too much, the lines above More's scroll, whole lines only, More's always in view")
  func railScrollsWholeLines() {
    let fit = KeyRowFit.rail(height: 200, key: KeyRowLayout.key, lines: 4, pinned: true, tools: true)
    let room = linesRoom(200)
    let across = room / KeyRowLayout.cell
    let shown = Int(across.rounded(.down)) - 1
    #expect(fit.shown == shown)
    #expect(fit.line * CGFloat(shown + 1) <= room)
    #expect(fit.line >= KeyRowLayout.cell)
    #expect(fit.line <= KeyRowLayout.key)
  }

  @Test(
    "at every rail height and text size, the lines that show stand whole in the room, none under a row's cell",
    arguments: [KeyRowLayout.key, KeyRowLayout.keyMost]
  )
  func railNeverCuts(key: CGFloat) {
    for height in stride(from: CGFloat(140), through: 700, by: 1) {
      for lines in 1...6 {
        let fit = KeyRowFit.rail(height: height, key: key, lines: lines, pinned: true, tools: true)
        let showing = (fit.shown ?? lines) + 1
        #expect(fit.line >= KeyRowFit.cell(key))
        #expect(fit.line <= KeyRowFit.key(key))
        #expect(fit.shown.map { $0 >= 1 && $0 < lines } ?? true)
        // Below a line and More's at a row's cell each, nothing can stand whole.
        if linesRoom(height, key: key) >= KeyRowFit.cell(key) * 2 {
          #expect(fit.line * CGFloat(showing) <= linesRoom(height, key: key) + 1e-9)
        }
      }
    }
  }
}
