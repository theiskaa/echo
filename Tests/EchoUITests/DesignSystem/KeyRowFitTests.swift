import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowFitTests {
  private let left: [KeyRowKey] = [.escape, .command]
  private let middle: [KeyRowKey] = [.shift, .option, .control, .tab, .paste, .space]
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

  private var least: CGFloat {
    key * KeyRowLayout.packedKey
  }

  // The standard row laid out `width` points wide, with the Keyboard key at the right card's end where `keyboard`.
  private func layout(_ width: CGFloat, keyboard: Bool = false, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, left: left, middle: middle, right: right + (keyboard ? [.keyboard] : []))
  }

  // Whether the row's keys pack closer in cards.
  private func packs(_ row: KeyRowFit.Layout) -> Bool {
    row.stand == .packed || row.stand == .scrolling
  }

  // The width the cards, their padding, the gaps and the middle in view take together.
  private func sum(_ row: KeyRowFit.Layout) -> CGFloat {
    let cards = CGFloat(row.left.isEmpty ? 2 : 3)
    let shown = row.scrolls ? row.left + row.right : row.keys
    let widths =
      shown
      .map(row.width(of:))
      .reduce(.zero, +)
    let scrolled = row.scrolls ? (CGFloat(row.whole) + row.cut) * row.pitch : .zero
    return widths + scrolled + KeyRowLayout.padding * 2 * cards + KeyRowLayout.cardGap * (cards - 1)
  }

  // The middle's card at a layout: its keys in view and its padding.
  private func middleCard(_ row: KeyRowFit.Layout) -> CGFloat {
    (CGFloat(row.whole) + row.cut) * row.pitch + KeyRowLayout.padding * 2
  }

  @Test("where every key fits with a cell to spare, the cards stand apart, the arrows still one joystick")
  func fitsWide() {
    let row = layout(488)
    #expect(row.stand == .apart)
    #expect(row.mode == .fits)
    #expect(row.right == right)
    #expect(row.keys.allSatisfy { row.width(of: $0) == key })
  }

  @Test("where the keys only just fit, they stand on one glass")
  func fitsExactly() {
    let row = layout(444)
    #expect(row.stand == .glass)
    #expect(row.mode == .fits)
    #expect(row.right == right)
  }

  @Test("where the keys don't fit, ⌘ stands alone at the leading end and esc leads the middle; the right card stays")
  func phoneCards() {
    for keyboard in [false, true] {
      let row = layout(390, keyboard: keyboard)
      #expect(packs(row))
      #expect(row.left == [.command])
      #expect(row.middle == [.escape] + middle)
      #expect(row.right == right + (keyboard ? [.keyboard] : []))
    }
  }

  @Test(
    "at a phone's widths the middle shows these keys whole, with the Keyboard key and without",
    arguments: [
      (320, true, 3), (375, true, 5), (390, true, 6), (402, true, 6), (440, true, 7), (466, true, 7),
      (320, false, 4), (375, false, 6), (390, false, 7), (402, false, 7), (440, false, 7),
    ]
  )
  func phoneWidths(width: Int, keyboard: Bool, whole: Int) {
    let row = layout(CGFloat(width), keyboard: keyboard)
    #expect(row.stand == (whole < 7 ? .scrolling : .packed))
    #expect(row.mode == (whole < 7 ? .threeCards : .fits))
    #expect(row.whole == whole)
    #expect(row.pitch >= least - 0.001 && row.pitch < key)
    #expect(row.width(of: .command) == key)
    #expect(row.width(of: .arrows) == key)
    #expect(row.width(of: .more) == row.pitch)
    #expect(row.width(of: .escape) == row.pitch)
    #expect(row.scrolls ? row.cut >= KeyRowLayout.cutLeast : row.cut == .zero)
    #expect(abs(sum(row) - CGFloat(width)) < 0.001)
  }

  @Test("at 466 points with no Keyboard key every key fits on one glass at a key's width, as on a wide row")
  func duoOpen() {
    let row = layout(466)
    #expect(row.stand == .glass)
    #expect(row.left == left)
  }

  @Test("at 390 points the middle shows all seven keys, or six and a cut beside the Keyboard key")
  func middleAt390() {
    let open = layout(390)
    let typing = layout(390, keyboard: true)
    #expect(open.whole == middle.count + 1 && open.cut == .zero)
    #expect(abs(middleCard(open) - 247.25) < 0.01)
    #expect(typing.whole == 6 && abs(typing.cut - 0.424) < 0.001)
    #expect(abs(middleCard(typing) - 216) < 0.01)
  }

  @Test("at every width the keys pack no closer than the least, cut two fifths to a half, and fill the row exactly")
  func cutAndSum() {
    for keyboard in [false, true] {
      for width in stride(from: CGFloat(280), through: keyboard ? 487 : 443, by: 1) {
        let row = layout(width, keyboard: keyboard)
        #expect(packs(row))
        #expect(row.pitch >= least - 0.001 && row.pitch < key)
        #expect(row.width(of: .arrows) == key)
        #expect(!row.scrolls || (row.cut >= KeyRowLayout.cutLeast && row.cut <= KeyRowLayout.cutMost))
        #expect(abs(sum(row) - width) < 0.001)
      }
    }
  }

  @Test("the width alone decides whether the keys pack")
  func widthDecides() {
    #expect(!packs(layout(444)))
    #expect(packs(layout(443)))
    #expect(!packs(layout(488, keyboard: true)))
    #expect(packs(layout(487, keyboard: true)))
  }

  @Test("a left card of one key keeps it, and one of two keeps the second, the first leading the middle")
  func personsOrder() {
    let one = KeyRowFit.layout(width: 320, key: key, left: [.escape], middle: middle, right: right)
    let swapped = KeyRowFit.layout(width: 320, key: key, left: [.command, .escape], middle: middle, right: right)
    #expect(one.left == [.escape] && one.middle == middle)
    #expect(swapped.left == [.escape] && swapped.middle == [.command] + middle)
  }

  @Test("a right card of More alone keeps a key's width, so its card stays round")
  func moreAlone() {
    let row = KeyRowFit.layout(width: 320, key: key, left: left, middle: middle, right: [.more])
    #expect(row.width(of: .more) == key)
    #expect(abs(sum(row) - 320) < 0.001)
  }

  @Test("a middle of one key keeps a key's width, so its card stays round")
  func middleAlone() {
    let row = KeyRowFit.layout(width: 223, key: key, left: left, middle: [], right: right + [.keyboard])
    #expect(row.left == [.command] && row.middle == [.escape])
    #expect(row.width(of: .escape) == key)
    #expect(!row.scrolls && row.pitch >= least)
    #expect(abs(sum(row) - 223) < 0.001)
  }

  @Test("at the largest key no key packs under the least and the row never runs past its width, 280 to 488 points")
  func largestKeys() {
    let most = KeyRowLayout.keyMost
    for keyboard in [false, true] {
      for width in stride(from: CGFloat(280), through: 488, by: 1) {
        let row = layout(width, keyboard: keyboard, key: most)
        #expect(packs(row))
        #expect(row.pitch >= most * KeyRowLayout.packedKey - 0.001)
        #expect(row.keys.allSatisfy { row.width(of: $0) <= most })
        #expect(sum(row) <= width + 0.001)
      }
    }
  }

  @Test("where the middle would show fewer than two keys whole, the left card joins it in the person's order")
  func leftJoins() {
    let row = layout(320, keyboard: true, key: KeyRowLayout.keyMost)
    #expect(row.mode == .twoCards)
    #expect(row.left.isEmpty)
    #expect(row.middle == left + middle)
    #expect(row.whole == 2)
    #expect(row.width(of: .arrows) == KeyRowLayout.keyMost)
    #expect(abs(sum(row) - 320) < 0.001)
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

  @Test("a glass holds as many whole cells as fit inside its padding, and one at least")
  func slots() {
    let inside = key * 6
    #expect(KeyRowFit.slots(width: inside + KeyRowLayout.padding * 2, key: key) == 6)
    #expect(KeyRowFit.slots(width: inside + KeyRowLayout.padding * 2 - 1, key: key) == 5)
    #expect(KeyRowFit.slots(width: 1, key: key) == 1)
  }

  @Test("in Customize Keys the row lays out at the window's width and is drawn smaller where the page is narrower")
  func previewShrinks() {
    let fit = KeyRowFit.preview(width: 800, room: 400)
    #expect(fit.width == 800)
    #expect(fit.scale == 0.5)
  }

  @Test("in Customize Keys the row is never drawn larger, and with no window's width it takes the page's whole")
  func previewNeverGrows() {
    #expect(KeyRowFit.preview(width: 400, room: 800) == (400, 1))
    #expect(KeyRowFit.preview(width: nil, room: 640) == (640, 1))
    #expect(KeyRowFit.preview(width: nil, room: 0) == (0, 1))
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
}
