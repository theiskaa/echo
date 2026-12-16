import SwiftUI
import Testing

@testable import EchoUI

struct TypingRowLayoutTests {
  // A line of body type at the default size, and at two larger ones, the second past a segment's height.
  private let lines: [CGFloat] = [22, 28, 40]

  @Test("the field's single line is as tall as the switch, a segment inside the switch's inset above and below")
  func fieldMatchesSwitch() {
    #expect(TypingRowLayout.inset == Spacing.xxs)
    for text in lines {
      let switchHeight = max(ControlLayout.segment, text) + Spacing.xxs * 2
      #expect(TypingRowLayout.line(text: text) == switchHeight)
      #expect(TypingRowLayout.field(text: text, lines: 1) == switchHeight)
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
    let across = TypingRowLayout.width(over: layout, in: width)
    let side = KeyRowSide(row.right)
    // The middle card takes room for its longer page, the person's keys or the shortcut keys, and More at its end.
    let middle = max(row.middle.count, row.shortcuts.count) + side.fixed.count
    let cards = [row.left.count, middle, side.tools.count]
      .filter { $0 > .zero }
      .map { KeyRowFit.card($0, cell: layout.cell) }
    let span = cards.reduce(CGFloat(cards.count - 1) * KeyRowLayout.cardGap, +)
    // Both centred in the row's width, so equal widths are equal edges.
    #expect(across == (layout.scrolls ? width : span))
    #expect(across <= width)
    #expect((width - across) / 2 == (width - (layout.scrolls ? width : span)) / 2)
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

  @Test("as the field grows upward, the circles stay on the middle of its last line")
  func circlesStayOnLastLine() {
    for text in lines {
      for count in 1...TypingRowLayout.mostLines {
        let field = TypingRowLayout.field(text: text, lines: count)
        let lastLineMiddle = TypingRowLayout.textPadding(text: text) + text / 2
        #expect(field == CGFloat(count) * text + TypingRowLayout.textPadding(text: text) * 2)
        #expect(circleMiddle(text) == lastLineMiddle)
      }
    }
  }

  @Test("the field grows to four lines, then shows the last four")
  func mostLines() {
    #expect(TypingRowLayout.mostLines == 4)
    #expect(TypingRowLayout.field(text: 22, lines: 9) == TypingRowLayout.field(text: 22, lines: 4))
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
