import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowFitTests {
  private let left: [KeyRowKey] = [.escape, .command]
  private let middle: [KeyRowKey] = [.shift, .option, .control, .tab, .paste, .space]
  private let right: [KeyRowKey] = [.more, .arrows]
  private let functions = (1...12)
    .map(KeyRowKey.function)
  private let mine: [KeyRowKey] = [.escape, .tab, .control, .option, .command, .shift, .paste]
  private let tools: [KeyRowKey] = [.more, .arrows, .keyboard]
  private let key = KeyRowLayout.key

  private var cell: CGFloat {
    KeyRowLayout.cell
  }

  // A row of two keys on the left, six in the middle, More and the arrows, laid out `width` points wide, with the
  // Keyboard key beside the arrows where `keyboard`.
  private func layout(_ width: CGFloat, keyboard: Bool = false, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, left: left, middle: middle, right: right + (keyboard ? [.keyboard] : []))
  }

  // The width the cards, their padding and the gaps between them take together, the middle as much as shows and More
  // at its end.
  private func sum(_ row: KeyRowFit.Layout) -> CGFloat {
    let shown = row.scrolls ? row.whole : row.slots
    let middleCard = CGFloat(shown + row.fixed.count) * row.cell + KeyRowLayout.padding * 2
    let leftCard = row.left.isEmpty ? [] : [KeyRowFit.card(row.left.count, cell: row.cell)]
    let tools = row.right.isEmpty ? [] : [KeyRowFit.card(row.right.count, cell: row.toolCell)]
    let cards = leftCard + [middleCard] + tools
    return cards.reduce(CGFloat(cards.count - 1) * KeyRowLayout.cardGap, +)
  }

  // The standard row's seven keys in the middle with no shortcut page, and on the right side More, the arrows and,
  // without a hardware keyboard, the Keyboard key. The row Echo ships, with its shortcut page, is fitted in the mobile
  // tests.
  private func seven(_ width: CGFloat, hardware: Bool = false, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width,
      key: key,
      left: [],
      middle: mine,
      right: [.more, .arrows] + (hardware ? [] : [.keyboard])
    )
  }

  @Test("where every card fits, every key shows one cell wide and nothing scrolls")
  func fitsWide() {
    let row = layout(1000)
    #expect(!row.scrolls)
    #expect(row.mode == .fits)
    #expect(row.left == left && row.middle == middle)
    #expect(row.fixed == [.more] && row.right == [.arrows])
    #expect(row.cell == cell)
    #expect(row.cell < row.key)
  }

  @Test("the cells narrow to their least before a key is out of sight, and a point less than that the middle scrolls")
  func widthDecides() {
    let needed = sum(layout(1000))
    #expect(layout(needed).cell == cell)
    // Two keys on the left, six in the middle and More share the narrowing; the lone tool's circle takes none.
    let least = needed - 9 * (cell - KeyRowLayout.cellLeast)
    #expect(!layout(least).scrolls)
    #expect(abs(layout(least).cell - KeyRowLayout.cellLeast) < 0.001)
    #expect(layout(least - 1).scrolls)
  }

  @Test("where the tools' extra width alone would hide a key, they keep a key's cell and every key shows")
  func toolsKeepAKeysCell() {
    let roomy = layout(1000, keyboard: true)
    #expect(roomy.toolExtra > .zero)
    let needed = sum(roomy)
    let snug = needed - CGFloat(roomy.right.count) * roomy.toolExtra
    for width in stride(from: snug, to: needed, by: 1) {
      let row = layout(width, keyboard: true)
      #expect(!row.scrolls)
      #expect(row.toolCell == row.cell)
    }
  }

  @Test("at every narrower width the middle shows whole keys alone, no cell under its least, the cards one gap apart")
  func wholeKeysAlone() {
    for keyboard in [false, true] {
      let roomy = layout(1000, keyboard: keyboard)
      let needed = sum(roomy) - CGFloat(roomy.right.count) * roomy.toolExtra
      for width in stride(from: CGFloat(280), to: needed, by: 1) {
        let row = layout(width, keyboard: keyboard)
        #expect(row.cell > KeyRowLayout.cellLeast - 0.001 && row.cell <= row.key)
        #expect(abs(sum(row) - width) < 0.001)
        guard row.scrolls else {
          continue
        }
        // One key more would leave the cells under their least, the tools' extra width given up for it.
        let shared = row.left.count + row.whole + row.fixed.count + (keyboard ? row.right.count : 0)
        let across = CGFloat(shared) * row.cell + CGFloat(keyboard ? row.right.count : 0) * row.toolExtra
        #expect(across < CGFloat(shared + 1) * KeyRowLayout.cellLeast)
      }
    }
  }

  @Test("More stands at the keys' card's end, and the arrows and the Keyboard key share the right card, a little wider")
  func rightSidePlaced() {
    for width: CGFloat in [377, 1000] {
      let row = layout(width, keyboard: true)
      #expect(row.fixed == [.more])
      #expect(row.right == [.arrows, .keyboard])
      #expect(row.toolCell == row.cell + row.toolExtra)
      #expect(row.middleCells == row.slots + 1)
    }
  }

  @Test("a tool standing alone is a circle exactly as wide as the row is tall, at every text size")
  func loneToolIsACircle() {
    for size in [key, KeyRowLayout.keyMost] {
      let row = layout(1000, keyboard: false, key: size)
      #expect(row.right == [.arrows])
      #expect(abs(KeyRowFit.card(1, cell: row.toolCell) - KeyRowFit.height(key: size)) < 0.001)
    }
    for width: CGFloat in [320, 377, 386] {
      let row = seven(width, hardware: true)
      #expect(abs(KeyRowFit.card(1, cell: row.toolCell) - KeyRowFit.height(key: key)) < 0.001)
    }
  }

  @Test(
    "seven keys with no shortcut page fit whole at an upright iPhone's widths, with a hardware keyboard or without",
    arguments: [(377, false), (386, false), (424, false), (377, true), (386, true), (424, true)]
  )
  func phoneFits(width: Int, hardware: Bool) {
    let row = seven(CGFloat(width), hardware: hardware)
    #expect(row.mode == .fits)
  }

  @Test(
    "seven keys with no shortcut page share what is left at an upright iPhone's widths, so they reach the edges",
    arguments: [(377, false), (386, false), (424, false), (377, true), (386, true)]
  )
  func phoneSpreads(width: Int, hardware: Bool) {
    let row = seven(CGFloat(width), hardware: hardware)
    #expect(abs(sum(row) - CGFloat(width)) < 0.001)
    #expect(row.cell >= cell)
    #expect(row.cell <= row.key)
  }

  @Test(
    "at 386 points and the largest text seven keys show four whole, and five where no Keyboard key takes room",
    arguments: [(false, 4), (true, 5)]
  )
  func phoneAtTheLargest(hardware: Bool, whole: Int) {
    let row = seven(386, hardware: hardware, key: KeyRowLayout.keyMost)
    #expect(row.scrolls)
    #expect(row.whole == whole)
    #expect(abs(sum(row) - 386) < 0.001)
  }

  @Test("with more to spare than a key's height lets each cell take, the cells keep their width and stand centred")
  func wideKeepsCells() {
    #expect(layout(600).cell == cell)
    #expect(layout(1000).cell == cell)
  }

  @Test("the left card keeps both its keys while the middle shows two whole, upright and sideways alike")
  func leftKeepsItsKeys() {
    for width in [CGFloat(320), 390, 874, 1180] {
      let row = layout(width, keyboard: true)
      #expect(row.left == left)
      #expect(row.middle == middle)
    }
  }

  @Test("where the middle would show fewer than two keys whole, the left card joins it in the person's order")
  func leftJoins() {
    let row = layout(320, keyboard: true, key: KeyRowLayout.keyMost)
    #expect(row.mode == .twoCards)
    #expect(row.left.isEmpty)
    #expect(row.middle == left + middle)
    #expect(row.whole >= 2)
    #expect(sum(row) <= 320 + 0.001)
  }

  @Test("a key's cell and its circle grow as its height does")
  func cellGrows() {
    #expect(KeyRowFit.cell(KeyRowLayout.key) == cell)
    #expect(abs(KeyRowFit.cell(KeyRowLayout.keyMost) - KeyRowLayout.keyMost * cell / key) < 0.001)
    #expect(KeyRowFit.highlight(key: key) == KeyRowLayout.highlight)
  }

  @Test("a key's circle stands clear of its neighbour's inside its cell")
  func circleClear() {
    #expect(KeyRowLayout.highlight < cell)
    #expect(KeyRowLayout.highlight < key)
  }

  @Test("the middle takes room for the longer of its pages, so the cards stand where they stood after a swap")
  func middleRoomForBoth() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .spotlight, .allKeys] + functions
    for width in [320, 377, 728, 1180, 1357] as [CGFloat] {
      let row = KeyRowFit.layout(width: width, key: key, left: left, middle: middle, right: right, shortcuts: shortcuts)
      let longer = KeyRowFit.layout(width: width, key: key, left: left, middle: shortcuts, right: right)
      #expect(row.slots == shortcuts.count)
      #expect(row.span(in: width) == longer.span(in: width))
      #expect(row.cell == longer.cell)
      #expect(row.whole == longer.whole)
    }
  }

  @Test("a page shows the person's keys, or the shortcut keys while swapped in")
  func pages() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .allKeys]
    let row = KeyRowFit.layout(width: 1357, key: key, left: left, middle: middle, right: right, shortcuts: shortcuts)
    #expect(row.page(swapped: false) == middle)
    #expect(row.page(swapped: true) == shortcuts)
    #expect(row.slots == middle.count)
  }

  @Test("where the left card's keys join a narrow middle, they stay first on the shortcut keys' page too")
  func joinedStayFirst() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .allKeys]
    let row = KeyRowFit.layout(width: 200, key: key, left: left, middle: middle, right: right, shortcuts: shortcuts)
    #expect(row.mode == .twoCards)
    #expect(row.page(swapped: false) == left + middle)
    #expect(row.page(swapped: true) == left + shortcuts)
  }

  private func withFavorites(_ favorites: [KeyRowKey], width: CGFloat, key: CGFloat) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, left: [], middle: mine, right: tools, shortcuts: favorites + [.allKeys])
  }

  @Test("at the largest keys a middle that scrolls shows whole keys only, its cells sharing the row's width")
  func wholeKeysAtTheLargest() {
    for width: CGFloat in [320, 377, 402, 440] {
      let row = KeyRowFit.layout(width: width, key: KeyRowLayout.keyMost, left: [], middle: mine, right: tools)
      #expect(row.scrolls)
      #expect(row.cell >= KeyRowLayout.cellLeast * KeyRowLayout.keyMost / key - 0.001)
      let cards =
        KeyRowFit.card(row.whole + 1, cell: row.cell) + KeyRowFit.card(2, cell: row.cell) + KeyRowLayout.cardGap
      #expect(abs(cards - width) < 0.001)
    }
  }

  @Test(
    "where the shortcut keys don't all show, All Keys stays in view at their end and the favorites before it scroll"
  )
  func allKeysPinned() {
    let favorites: [KeyRowKey] = [
      .macCommand(.undo), .macCommand(.copy), .macCommand(.selectAll), .macCommand(.find), .macCommand(.switchApp),
      .spotlight, .macCommand(.screenshot),
    ]
    let sizes: [(width: CGFloat, key: CGFloat)] = [
      (320, key), (376, key), (402, KeyRowLayout.keyMost), (440, KeyRowLayout.keyMost),
    ]
    for size in sizes {
      let row = withFavorites(favorites, width: size.width, key: size.key)
      #expect(row.scrolls)
      #expect(row.pinnedShortcuts == [.allKeys])
      #expect(row.scrollingShortcuts == favorites)
      #expect(row.shortcutsRoom.whole == row.whole - 1)
      #expect(row.page(swapped: false) == mine)
      #expect(row.whole <= mine.count)
    }
    let wide = withFavorites(favorites, width: 377, key: key)
    #expect(!wide.scrolls)
    #expect(wide.pinnedShortcuts.isEmpty)
    #expect(wide.page(swapped: true) == favorites + [.allKeys])
    let largest = withFavorites(favorites, width: 386, key: KeyRowLayout.keyMost)
    #expect(largest.shortcutsRoom.whole == 3)
    #expect(largest.pinnedShortcuts == [.allKeys])
  }

  @Test("where every shortcut key shows whole, as on an iPad's row or with few favorites, nothing is pinned")
  func nothingPinned() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .spotlight, .allKeys]
    let wide = KeyRowFit.layout(width: 820, key: key, left: [], middle: mine, right: right, shortcuts: shortcuts)
    #expect(!wide.scrolls)
    #expect(wide.pinnedShortcuts.isEmpty)
    #expect(wide.page(swapped: true) == shortcuts)
    let phone = KeyRowFit.layout(width: 340, key: key, left: [], middle: mine, right: tools, shortcuts: shortcuts)
    #expect(phone.scrolls)
    #expect(phone.pinnedShortcuts.isEmpty)
    #expect(phone.scrollingShortcuts == shortcuts)
    #expect(phone.whole >= shortcuts.count)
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

  @Test("a key grows with the text up to the most a key takes, and never under the touch minimum")
  func keyWidths() {
    #expect(KeyRowFit.key(30) == KeyRowLayout.key)
    #expect(KeyRowFit.key(50) == 50)
    #expect(KeyRowFit.key(90) == KeyRowLayout.keyMost)
    #expect(KeyRowFit.height(key: KeyRowLayout.key) == KeyRowLayout.key + KeyRowLayout.padding * 2)
  }
}
