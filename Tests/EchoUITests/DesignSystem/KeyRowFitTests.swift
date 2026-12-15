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
  // Thirty-nine keys, for panels of every size up to it.
  private var many: [KeyRowKey] {
    functions + others + [.customize] + later + [.tab, .space, .escape, .returnKey, .delete, .control, .option]
  }

  private var cell: CGFloat {
    KeyRowLayout.cell
  }

  // The standard row laid out `width` points wide, with the Keyboard key in its circle at the row's end where
  // `keyboard`.
  private func layout(_ width: CGFloat, keyboard: Bool = false, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, left: left, middle: middle, right: right + (keyboard ? [.keyboard] : []))
  }

  // The width the cards, the keyboard's circle, their padding and the gaps between them take together, the middle as
  // much as shows and More at its end.
  private func sum(_ row: KeyRowFit.Layout) -> CGFloat {
    let shown = row.scrolls ? CGFloat(row.whole) + row.cut : CGFloat(row.slots)
    let middleCard = (shown + CGFloat(row.fixed.count)) * row.cell + KeyRowLayout.padding * 2
    let sides = [row.left, row.right]
      .filter { !$0.isEmpty }
      .map { KeyRowFit.card($0.count, cell: row.cell) }
    let circle = row.circle == nil ? [] : [KeyRowFit.height(key: row.key)]
    let cards = [middleCard] + sides + circle
    return cards.reduce(CGFloat(cards.count - 1) * KeyRowLayout.cardGap, +)
  }

  // The standard upright phone's row: the person's keys in the middle, and on the right side More, the arrows and,
  // without a hardware keyboard, the Keyboard key.
  private func phone(_ width: CGFloat, hardware: Bool = false, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width,
      key: key,
      left: [],
      middle: [.escape, .tab, .control, .option, .shift, .command, .paste],
      right: [.more, .arrows] + (hardware ? [] : [.keyboard])
    )
  }

  @Test("where every card fits, every key shows one cell wide and nothing scrolls")
  func fitsWide() {
    let row = layout(1000)
    #expect(!row.scrolls)
    #expect(row.mode == .fits)
    #expect(row.left == left && row.middle == middle)
    #expect(row.fixed == [.more] && row.right == [.arrows] && row.circle == nil)
    #expect(row.cell == cell)
    #expect(row.cell < row.key)
  }

  @Test("the cards fit at their cells, padding and gaps, and a point less the middle scrolls")
  func widthDecides() {
    let needed = sum(layout(1000))
    #expect(!layout(needed).scrolls)
    #expect(layout(needed - 1).scrolls)
    #expect(abs(sum(layout(needed)) - needed) < 0.001)
  }

  @Test(
    "at every narrower width the middle scrolls, never squeezed, the next key mostly in view, the cards one gap apart"
  )
  func neverSqueezed() {
    for keyboard in [false, true] {
      let needed = sum(layout(1000, keyboard: keyboard))
      for width in stride(from: CGFloat(280), to: needed, by: 1) {
        let row = layout(width, keyboard: keyboard)
        #expect(row.scrolls)
        #expect(row.cell > cell - 0.001 && row.cell <= row.key)
        #expect(row.cut >= KeyRowLayout.cutLeast && row.cut <= KeyRowLayout.cutMost)
        #expect(abs(sum(row) - width) < 0.001)
      }
    }
  }

  @Test("More stands at the keys' card's end, the arrows in the right card, the Keyboard key in its circle")
  func rightSidePlaced() {
    for width: CGFloat in [377, 1000] {
      let row = layout(width, keyboard: true)
      #expect(row.fixed == [.more])
      #expect(row.right == [.arrows])
      #expect(row.circle == .keyboard)
      #expect(row.middleCells == row.slots + 1)
    }
  }

  @Test("the keyboard's circle is exactly as wide as the row is tall, one gap after the right card")
  func circleAsTallAsTheRow() {
    for size in [key, KeyRowLayout.keyMost] {
      let with = layout(1000, keyboard: true, key: size)
      let without = layout(1000, keyboard: false, key: size)
      let circle = with.span(in: 1000) - without.span(in: 1000) - KeyRowLayout.cardGap
      #expect(abs(circle - KeyRowFit.height(key: size)) < 0.001)
    }
  }

  @Test(
    "on an upright iPhone with a hardware keyboard every key of the standard row fits whole",
    arguments: [377, 386, 424]
  )
  func phoneFitsWithHardwareKeyboard(width: Int) {
    let row = phone(CGFloat(width), hardware: true)
    #expect(row.mode == .fits)
    #expect(row.cut == .zero)
    #expect(row.circle == nil)
  }

  @Test(
    "on an upright iPhone without a hardware keyboard the keys scroll, the next key cut under the fade before More",
    arguments: [(377, 5), (386, 6)]
  )
  func phoneScrollsWithTheCircle(width: Int, whole: Int) {
    let row = phone(CGFloat(width))
    #expect(row.scrolls)
    #expect(row.whole == whole)
    #expect(row.cut >= KeyRowLayout.cutLeast)
    #expect(abs(sum(row) - CGFloat(width)) < 0.001)
  }

  @Test(
    "on an upright iPhone where the standard row fits, its cells share what is left, so it reaches its room's edges",
    arguments: [(377, true), (386, true), (424, false)]
  )
  func phoneSpreads(width: Int, hardware: Bool) {
    let row = phone(CGFloat(width), hardware: hardware)
    #expect(row.mode == .fits)
    #expect(abs(sum(row) - CGFloat(width)) < 0.001)
    #expect(row.cell >= cell)
    #expect(row.cell <= row.key)
  }

  @Test(
    "on an upright iPhone at the largest text the keys show whole only: three without a hardware keyboard, five with",
    arguments: [(false, 3), (true, 5)]
  )
  func phoneAtTheLargest(hardware: Bool, whole: Int) {
    let row = phone(386, hardware: hardware, key: KeyRowLayout.keyMost)
    #expect(row.scrolls)
    #expect(row.whole == whole)
    #expect(row.cut == .zero)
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

  @Test("the panel of the Mac's commands takes as few lines as fit, differing by one at most, the longer first")
  func panelLines() {
    for count in 1...many.count {
      let keys = Array(many.prefix(count))
      for cells in 1...30 {
        let lines = KeyRowFit.lines(keys, cells: cells)
        let counts = lines.map(\.count)
        #expect(Array(lines.joined()) == keys)
        #expect(counts.allSatisfy { $0 <= cells })
        #expect((lines.count - 1) * cells < keys.count)
        #expect(counts == counts.sorted(by: >))
        #expect((counts.first ?? .zero) - (counts.last ?? .zero) <= 1)
      }
    }
  }

  @Test("no line of the panel of the Mac's commands leaves one alone where a line holds three cells or more")
  func panelNoneAlone() {
    for count in 2...many.count {
      let keys = Array(many.prefix(count))
      for cells in 3...30 {
        let alone = KeyRowFit.lines(keys, cells: cells)
          .contains { $0.count == 1 }
        #expect(!alone)
      }
    }
  }

  @Test("the panel shares its commands evenly: twenty-one in five cells go five, four, four, four and four")
  func panelBalance() {
    let keys = functions + others + [.customize]
    let counts = [(21, 5), (25, 10), (25, 6), (25, 18), (25, 4)]
      .map { count, cells in
        KeyRowFit.lines(Array(keys.prefix(count)), cells: cells)
          .map(\.count)
      }
    #expect(counts == [[5, 4, 4, 4, 4], [9, 8, 8], [5, 5, 5, 5, 5], [13, 12], [4, 4, 4, 4, 3, 3, 3]])
  }

  @Test("a cell of the panel shares its width inside its padding, never over the most, never under a key's")
  func panelCell() {
    let lines = KeyRowFit.lines(functions + others + [.customize], cells: 6)
    let inside = 300 + KeyRowLayout.padding * 2
    #expect(KeyRowFit.panelCell(width: inside, key: key, lines: lines) == 60)
    #expect(KeyRowFit.panelCell(width: 1, key: key, lines: lines) == cell)
    #expect(KeyRowFit.panelCell(width: 2000, key: key, lines: lines) == key * KeyRowLayout.panelCellMost)
  }

  @Test("the panel's lines scroll in the room left under its title only where they don't all fit, none in no room")
  func panelScroll() {
    let line = KeyRowFit.panelLine(key: key)
    let title: CGFloat = 40
    let whole = line * 9 + title + KeyRowLayout.padding * 2
    #expect(KeyRowFit.panelScroll(lines: 9, key: key, room: whole, title: title) == nil)
    let short = KeyRowFit.panelScroll(lines: 9, key: key, room: whole - 1, title: title) ?? .zero
    #expect(abs(short - (line * 9 - 1)) < 0.001)
    #expect(KeyRowFit.panelScroll(lines: 9, key: key, room: title, title: title) == .zero)
  }

  @Test("a phone's panel holds four cells across, a wide row's six at most, and one at least")
  func panelColumns() {
    #expect(KeyRowFit.panelColumns(width: 386, key: key) == 4)
    #expect(KeyRowFit.panelColumns(width: 1180, key: key) == KeyRowLayout.panelColumnsMost)
    #expect(KeyRowFit.panelColumns(width: 1, key: key) == 1)
  }

  @Test("the middle takes room for the longer of its pages, so the cards stand where they stood after a swap")
  func middleRoomForBoth() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .spotlight, .allKeys] + functions
    for width in [377, 728, 1180, 1357] as [CGFloat] {
      let row = KeyRowFit.layout(width: width, key: key, left: left, middle: middle, right: right, shortcuts: shortcuts)
      let longer = KeyRowFit.layout(width: width, key: key, left: left, middle: shortcuts, right: right)
      #expect(row.slots == shortcuts.count)
      #expect(row.span(in: width) == longer.span(in: width))
      #expect(row.cell == longer.cell)
      #expect(row.whole == longer.whole)
      #expect(row.cut == longer.cut)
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

  @Test("at the largest keys a middle that scrolls shows whole keys only, its cells sharing the row's width")
  func wholeKeysAtTheLargest() {
    let mine: [KeyRowKey] = [.escape, .tab, .control, .option, .shift, .command, .paste]
    let tools: [KeyRowKey] = [.more, .arrows, .keyboard]
    for width: CGFloat in [320, 377, 402, 440] {
      let row = KeyRowFit.layout(width: width, key: KeyRowLayout.keyMost, left: [], middle: mine, right: tools)
      #expect(row.scrolls)
      #expect(row.cut == .zero)
      #expect(row.cell >= KeyRowFit.cell(KeyRowLayout.keyMost))
      let cards =
        KeyRowFit.card(row.whole + 1, cell: row.cell) + KeyRowFit.card(1, cell: row.cell)
        + KeyRowFit.height(key: KeyRowLayout.keyMost) + KeyRowLayout.cardGap * 2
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
    let mine: [KeyRowKey] = [.escape, .tab, .control, .option, .shift, .command, .paste]
    let tools: [KeyRowKey] = [.more, .arrows, .keyboard]
    let sizes: [(width: CGFloat, key: CGFloat)] = [
      (320, key), (377, key), (402, key), (402, KeyRowLayout.keyMost), (440, KeyRowLayout.keyMost),
    ]
    for size in sizes {
      let row = KeyRowFit.layout(
        width: size.width,
        key: size.key,
        left: [],
        middle: mine,
        right: tools,
        shortcuts: favorites + [.allKeys]
      )
      #expect(row.scrolls)
      #expect(row.pinnedShortcuts == [.allKeys])
      #expect(row.scrollingShortcuts == favorites)
      // At the largest keys no key shows cut, so All Keys takes the last whole key's place.
      let scrolling = size.key < KeyRowLayout.keyMost ? row.whole : row.whole - 1
      #expect(row.shortcutsRoom.whole == scrolling)
      #expect(row.shownWhole(swapped: true) == Array(favorites.prefix(scrolling)) + [.allKeys])
      #expect(row.shownWhole(swapped: false) == Array(mine.prefix(row.whole)))
    }
    let phone = KeyRowFit.layout(
      width: 386,
      key: key,
      left: [],
      middle: mine,
      right: tools,
      shortcuts: favorites + [.allKeys]
    )
    #expect(
      phone.shownWhole(swapped: true) == [
        .macCommand(.undo), .macCommand(.copy), .macCommand(.selectAll), .macCommand(.find), .macCommand(.switchApp),
        .spotlight, .allKeys,
      ]
    )
    #expect(
      KeyRowFit.layout(width: 428, key: key, left: [], middle: mine, right: tools, shortcuts: favorites + [.allKeys])
        .shownWhole(swapped: true) == favorites + [.allKeys]
    )
    let largest = KeyRowFit.layout(
      width: 386,
      key: KeyRowLayout.keyMost,
      left: [],
      middle: mine,
      right: tools,
      shortcuts: favorites + [.allKeys]
    )
    #expect(
      largest.shownWhole(swapped: true) == [.macCommand(.undo), .macCommand(.copy), .allKeys]
    )
  }

  @Test(
    "pinned All Keys stands on its page's one pitch, as far from the card's end as the first key from its start"
  )
  func allKeysOnPitch() {
    let favorites: [KeyRowKey] = [
      .macCommand(.undo), .macCommand(.copy), .macCommand(.selectAll), .macCommand(.find), .macCommand(.switchApp),
      .spotlight, .macCommand(.screenshot), .macCommand(.save), .macCommand(.newTab),
    ]
    let mine: [KeyRowKey] = [.escape, .tab, .control, .option, .shift, .command, .paste]
    let sizes: [(width: CGFloat, key: CGFloat)] = [
      (320, key), (377, key), (386, key), (402, key), (402, KeyRowLayout.keyMost), (440, KeyRowLayout.keyMost),
    ]
    for size in sizes {
      let row = KeyRowFit.layout(
        width: size.width,
        key: size.key,
        left: [],
        middle: mine,
        right: [.more, .arrows, .keyboard],
        shortcuts: favorites + [.allKeys]
      )
      let room = row.shortcutsRoom
      let inside = (CGFloat(row.whole) + row.cut) * row.cell
      let pitch = room.cell
      let first = pitch / 2
      let pinned = (CGFloat(room.whole) + room.cut) * pitch + pitch / 2
      #expect(row.pinnedShortcuts == [.allKeys])
      #expect(room.cut == .zero)
      #expect(abs(CGFloat(room.whole + 1) * pitch - inside) < 0.001)
      #expect(abs(pinned - CGFloat(room.whole) * pitch - first) < 0.001)
      #expect(abs((inside - pinned) - first) < 0.001)
      #expect(abs(pitch - row.cell) <= row.cell / 2 / CGFloat(room.whole + 1))
    }
  }

  @Test("where every shortcut key shows whole, as on an iPad's row or with few favorites, nothing is pinned")
  func nothingPinned() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .spotlight, .allKeys]
    let mine: [KeyRowKey] = [.escape, .tab, .control, .option, .shift, .command, .paste]
    let wide = KeyRowFit.layout(width: 820, key: key, left: [], middle: mine, right: right, shortcuts: shortcuts)
    #expect(!wide.scrolls)
    #expect(wide.pinnedShortcuts.isEmpty)
    #expect(wide.shownWhole(swapped: true) == shortcuts)
    let tools: [KeyRowKey] = [.more, .arrows, .keyboard]
    let phone = KeyRowFit.layout(width: 370, key: key, left: [], middle: mine, right: tools, shortcuts: shortcuts)
    #expect(phone.scrolls)
    #expect(phone.pinnedShortcuts.isEmpty)
    #expect(phone.shownWhole(swapped: true) == shortcuts)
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

  @Test("a panel of one command is one line")
  func oneCommandPanel() {
    #expect(KeyRowFit.lines([KeyRowKey.customize], cells: 8) == [[.customize]])
  }

  @Test("a key grows with the text up to the most a key takes, and never under the touch minimum")
  func keyWidths() {
    #expect(KeyRowFit.key(30) == KeyRowLayout.key)
    #expect(KeyRowFit.key(50) == 50)
    #expect(KeyRowFit.key(90) == KeyRowLayout.keyMost)
    #expect(KeyRowFit.height(key: KeyRowLayout.key) == KeyRowLayout.key + KeyRowLayout.padding * 2)
  }
}
