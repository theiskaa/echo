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

  @Test("where every key fits with three cells to spare, the arrows are four keys and the cards stand apart")
  func fitsWide() {
    let row = layout(1000)
    #expect(row.mode == .fits)
    #expect(!row.scrolls)
    #expect(row.right == [.more, .left, .up, .down, .right])
    #expect(row.apart)
  }

  @Test("where the keys only just fit, the arrows are one pad and the keys stand on one glass")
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

  @Test("More's tray fills its lines in order, the F-keys first, and never leaves Customize alone")
  func trayLines() {
    let keys = functions + others + [.customize]
    let lines = KeyRowFit.tray(keys, cells: 8)
    #expect(Array(lines.joined()) == keys)
    #expect(lines[0] == Array(functions[0..<8]))
    #expect(lines.allSatisfy { $0.count > 1 })
    #expect(lines.last == [.notificationCenter, .customize])
  }

  @Test("F-keys break only between fours")
  func functionFours() {
    for cells in 4...12 {
      for line in KeyRowFit.tray(functions + others + [.customize], cells: cells) {
        let keys = line.filter { functions.contains($0) }
        guard case .function(let number) = keys.first else {
          continue
        }
        #expect((number - 1) % 4 == 0)
        #expect(keys.count % 4 == 0)
      }
    }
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
