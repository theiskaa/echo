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

  @Test("More's tray takes as few lines as fit, all as long as the first but the last, in order")
  func trayLines() {
    let keys = functions + others + [.customize]
    for cells in 1...30 {
      let lines = KeyRowFit.tray(keys, cells: cells)
      let across = lines.first?.count ?? .zero
      let even = lines.dropLast()
        .allSatisfy { $0.count == across }
      #expect(Array(lines.joined()) == keys)
      #expect(lines.count == (keys.count + cells - 1) / cells)
      #expect(across <= cells)
      #expect(even)
    }
  }

  @Test("More's tray balances its lines: twenty-five keys go five by five, nine, nine and seven, or thirteen, twelve")
  func trayBalance() {
    let keys = functions + others + [.customize]
    let counts = [6, 10, 18].map { cells in
      KeyRowFit.tray(keys, cells: cells)
        .map(\.count)
    }
    #expect(counts == [[5, 5, 5, 5, 5], [9, 9, 7], [13, 12]])
  }

  @Test("a cell of More's tray is the tray's width inside its padding, shared by its columns")
  func trayCell() {
    let lines = KeyRowFit.tray(functions + others + [.customize], cells: 6)
    #expect(KeyRowFit.trayCell(width: 300 + KeyRowLayout.padding * 2, lines: lines) == 60)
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
