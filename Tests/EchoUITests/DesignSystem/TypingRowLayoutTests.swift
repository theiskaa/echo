import SwiftUI
import Testing

@testable import EchoUI

struct TypingRowLayoutTests {
  @Test("with no keys row the typing row is centred in its room")
  func columnCentred() {
    #expect(TypingRowLayout.column(in: 935) == 167.5...767.5)
  }

  // A line of body type at the default size, and at two larger ones, the second past a segment's height.
  private let lines: [CGFloat] = [22, 28, 40]

  @Test("the lines kept apart leave the row its room under the bar, and never go under a line and a half")
  func keptLines() {
    #expect(TypingRowLayout.kept(160, in: .infinity, over: 44) == 160)
    let sideways = TypingRowLayout.kept(160, in: 160, over: 44)
    #expect(sideways < 160 - 44 && sideways > TypingRowLayout.leastKept)
    #expect(TypingRowLayout.kept(160, in: 90, over: 44) == TypingRowLayout.leastKept)
    #expect(TypingRowLayout.kept(320, in: 90, over: 44) == TypingRowLayout.leastKept * 2)
  }

  @Test("past the most lines the field shows the last ones, or else the caret's with the one before it")
  func caretInSight() {
    func lowered(_ caret: CGFloat?) -> CGFloat {
      TypingRowLayout.lowered(220, in: 88, caret: caret, line: 22)
    }
    #expect(lowered(nil) == 0 && lowered(198) == 0 && lowered(154) == 0)
    // Its line second from the top, and at the text's start the first.
    #expect(lowered(88) == 66)
    #expect(lowered(0) == 132)
    #expect(TypingRowLayout.lowered(66, in: 88, caret: 0, line: 22) == 0)
  }

  @Test("the field's single line is as tall as the switch, a segment inside the switch's inset above and below")
  func fieldMatchesSwitch() {
    #expect(TypingRowLayout.inset == Spacing.xxs)
    for text in lines {
      let switchHeight = max(ControlLayout.segment, text) + Spacing.xxs * 2
      #expect(TypingRowLayout.line(text: text) == switchHeight)
    }
  }

  @Test(
    "over the keys row the row stands across the cards, edge to edge, centred with them",
    arguments: [377, 728, 804, 1164] as [CGFloat]
  )
  func acrossTheCards(width: CGFloat) {
    let row = PreviewStates.keyRow
    let layout = KeyRowFit.layout(
      width: width,
      key: KeyRowLayout.key,
      left: row.left,
      middle: row.middle,
      right: row.right,
      shortcuts: row.shortcuts
    )
    let stands = KeyRowParting.span(layout, in: width, fold: nil)
    let side = KeyRowSide(row.right)
    // The middle card takes room for its longer page, the person's keys or the shortcut keys, and More at its end.
    let middle = max(row.middle.count, row.shortcuts.count) + side.fixed.count
    let cards = [(row.left.count, layout.leftCell), (middle, layout.cell), (side.tools.count, layout.toolCell)]
      .filter { $0.0 > .zero }
      .map { KeyRowFit.card($0.0, cell: $0.1) }
    let span = cards.reduce(CGFloat(cards.count - 1) * KeyRowLayout.cardGap, +)
    let across = layout.scrolls ? width : span
    #expect(abs(stands.lowerBound - (width - across) / 2) < 0.01)
    #expect(abs(stands.upperBound - (width + across) / 2) < 0.01)
  }

  @Test("with no keys row under it the row stands centred in its own column, or across a narrower room")
  func columnAlone() {
    #expect(TypingRowLayout.column(in: 800) == 100...700)
    #expect(TypingRowLayout.column(in: 380) == 0...380)
  }

  @Test("a circle is a segment's height, standing in the field as a segment stands in the switch")
  func circleMatchesSegment() {
    #expect(TypingRowLayout.circle(text: 22) == ControlLayout.segment)
    for text in lines {
      #expect(TypingRowLayout.circle(text: text) + TypingRowLayout.inset * 2 == TypingRowLayout.line(text: text))
    }
  }

  @Test("one line of words is centred in the field, on the circles' and the switch's middle")
  func oneLineCentred() {
    for text in lines {
      let line = TypingRowLayout.line(text: text)
      let padding = TypingRowLayout.textPadding(text: text)
      #expect(padding * 2 + text == line)
      #expect(circleMiddle(text) == line / 2)
    }
  }

  @Test("as the field grows upward, the circles stay on the middle of its last line, as far above its foot")
  func circlesStayOnLastLine() {
    for text in lines {
      let lastLineMiddle = TypingRowLayout.textPadding(text: text) + text / 2
      #expect(circleMiddle(text) == lastLineMiddle)
    }
  }

  @Test("the field grows to four lines, which the ruler holds empty")
  func mostLines() {
    #expect(TypingRowLayout.mostLines == 4)
    #expect(TypingRowLayout.ruler == "\n\n\n")
  }

  @Test("the row's gaps are one: the keys row's between its cards and between the row and the keys row")
  func equalGaps() {
    #expect(TypingRowLayout.gap == KeyRowLayout.cardGap)
    #expect(TypingRowLayout.gap == KeyRowLayout.lift)
  }

  @Test("the field's words start as far in as a segment's words stand in the switch")
  func insets() {
    #expect(TypingRowLayout.textInset == Spacing.xxs + Spacing.m)
  }

  @Test("on a wide room the row is the board's column, wider than the keys row's ten keys")
  func column() {
    let cell = KeyRowLayout.cell
    let keys = KeyRowFit.card(7, cell: cell) + KeyRowLayout.cardGap + KeyRowFit.card(3, cell: cell)
    #expect(TypingRowLayout.column == 600)
    #expect(TypingRowLayout.column > keys)
  }

  // How high above the field's foot a circle's middle stands, bottom-aligned inside the field.
  private func circleMiddle(_ text: CGFloat) -> CGFloat {
    TypingRowLayout.inset + TypingRowLayout.circle(text: text) / 2
  }
}
