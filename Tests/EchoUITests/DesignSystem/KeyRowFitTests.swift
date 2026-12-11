import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowFitTests {
  private let left: [KeyRowKey] = [.escape, .command]
  private let middle: [KeyRowKey] = [.shift, .option, .control, .tab, .paste, .mode]
  private let right: [KeyRowKey] = [.more, .arrows]
  private let functions = (1...12)
    .map(KeyRowKey.function)
  private let others: [KeyRowKey] = [
    .forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight, .missionControl, .appWindows,
    .showDesktop, .apps, .notificationCenter,
  ]
  private let key = KeyRowLayout.key
  private let later = (13...19)
    .map(KeyRowKey.function)
  // Thirty-nine keys, for trays of every size up to it.
  private var many: [KeyRowKey] {
    functions + others + [.customize] + later + [.tab, .space, .escape, .returnKey, .delete, .control, .option]
  }

  // The standard row laid out `width` points wide.
  private func layout(_ width: CGFloat, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, left: left, middle: middle, right: right)
  }

  // The width the cards, the gaps, the middle in view and its spare room take together.
  private func sum(_ row: KeyRowFit.Layout) -> CGFloat {
    let cards = CGFloat(row.mode == .threeCards ? 3 : 2)
    let side = CGFloat(row.left.count + row.right.count) * key
    let gaps = KeyRowLayout.cardGap * (cards - 1) + KeyRowLayout.padding * 2 * cards
    let middle = (CGFloat(row.whole) + row.cut) * key
    return side + gaps + middle + row.spare.leading + row.spare.trailing
  }

  @Test("where every key fits with a cell to spare, the cards stand apart, the arrows still one joystick")
  func fitsWide() {
    let row = layout(488)
    #expect(row.mode == .fits)
    #expect(!row.scrolls)
    #expect(row.right == right)
    #expect(row.apart)
  }

  @Test("where the keys only just fit, they stand on one glass")
  func fitsExactly() {
    let row = layout(444)
    #expect(row.mode == .fits)
    #expect(row.right == right)
    #expect(!row.apart)
  }

  @Test("on a phone the middle scrolls between the left card and the right, three keys whole and half the next")
  func phone() {
    let row = layout(377)
    #expect(row.mode == .threeCards)
    #expect(row.left == left)
    #expect(row.middle == middle)
    #expect(row.whole == 3)
    #expect(row.cut == 0.5)
    #expect(row.spare.leading == row.spare.trailing)
  }

  @Test("where the middle would show fewer than two keys whole, the left card joins it and the room left trails")
  func leftJoins() {
    let row = layout(304)
    #expect(row.mode == .twoCards)
    #expect(row.left.isEmpty)
    #expect(row.middle == left + middle)
    #expect(row.whole == 4)
    #expect(row.spare.leading == .zero)
  }

  @Test("at every width the middle shows two fifths to a half of its next key, and the parts fill the row exactly")
  func cutAndSum() {
    for width in stride(from: CGFloat(280), through: 443, by: 1) {
      let row = layout(width)
      #expect(row.scrolls)
      #expect(row.cut >= KeyRowLayout.cutLeast && row.cut <= KeyRowLayout.cutMost)
      #expect(row.spare.leading >= .zero && row.spare.trailing >= .zero)
      #expect(abs(sum(row) - width) < 0.001)
    }
  }

  @Test("the width alone decides whether the middle scrolls")
  func widthDecides() {
    #expect(layout(444).mode == .fits)
    #expect(layout(443).mode == .threeCards)
  }

  @Test("More's tray takes as few lines as fit, its lines differing by one key at most, the longer first, in order")
  func trayLines() {
    for count in 1...many.count {
      let keys = Array(many.prefix(count))
      for cells in 1...30 {
        let lines = KeyRowFit.tray(keys, cells: cells)
        let counts = lines.map(\.count)
        #expect(Array(lines.joined()) == keys)
        #expect(counts.allSatisfy { $0 <= cells })
        #expect((lines.count - 1) * cells < keys.count)
        #expect(counts == counts.sorted(by: >))
        #expect((counts.first ?? .zero) - (counts.last ?? .zero) <= 1)
      }
    }
  }

  @Test("no line of More's tray leaves a key alone where a line holds three cells or more")
  func trayNoneAlone() {
    for count in 2...many.count {
      let keys = Array(many.prefix(count))
      for cells in 3...30 {
        let alone = KeyRowFit.tray(keys, cells: cells)
          .contains { $0.count == 1 }
        #expect(!alone)
      }
    }
  }

  @Test("More's tray shares its keys evenly: twenty-one in five cells go five, four, four, four and four")
  func trayBalance() {
    let keys = functions + others + [.customize]
    let counts = [(21, 5), (25, 10), (25, 6), (25, 18), (25, 4)]
      .map { count, cells in
        KeyRowFit.tray(Array(keys.prefix(count)), cells: cells)
          .map(\.count)
      }
    #expect(counts == [[5, 4, 4, 4, 4], [9, 8, 8], [5, 5, 5, 5, 5], [13, 12], [4, 4, 4, 4, 3, 3, 3]])
  }

  @Test("a cell of More's tray is the tray's width inside its padding shared by its longest line, never under a key")
  func trayCell() {
    let lines = KeyRowFit.tray(functions + others + [.customize], cells: 6)
    let inside = 300 + KeyRowLayout.padding * 2
    #expect(KeyRowFit.trayCell(width: inside, key: key, lines: lines) == 60)
    #expect(KeyRowFit.trayCell(width: 1, key: key, lines: lines) == key)
  }

  @Test("a tray of one key is one line")
  func oneKeyTray() {
    #expect(KeyRowFit.tray([.customize], cells: 8) == [[.customize]])
  }

  @Test("a key grows with the text up to the most a key takes, and never under the touch minimum")
  func keyWidths() {
    #expect(KeyRowFit.key(30) == KeyRowLayout.key)
    #expect(KeyRowFit.key(50) == 50)
    #expect(KeyRowFit.key(90) == KeyRowLayout.keyMost)
    #expect(KeyRowFit.height(key: KeyRowLayout.key) == KeyRowLayout.key + KeyRowLayout.padding * 2)
  }

  @Test("at the largest key, a phone's left card joins the middle")
  func largestKeys() {
    #expect(layout(377, key: KeyRowLayout.keyMost).mode == .twoCards)
  }
}
