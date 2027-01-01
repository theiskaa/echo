import CoreGraphics
import Testing

@testable import EchoUI

struct CommandPanelLayoutTests {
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

  // `count` of the Mac's commands, as the panel shows them.
  private func items(_ count: Int) -> [CommandPanelState.Item] {
    let commands = Array(MacCommand.allCases.prefix(count))
    return commands.map { command in
      CommandPanelState.Item(command: command, name: "\(command)", keys: "", spoken: "", symbol: "")
    }
  }

  @Test("the panel of the Mac's commands takes as few lines as fit, differing by one at most, the longer first")
  func panelLines() {
    for count in 1...many.count {
      let keys = Array(many.prefix(count))
      for cells in 1...30 {
        let lines = CommandPanelLayout.lines(keys, cells: cells)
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
        let alone = CommandPanelLayout.lines(keys, cells: cells)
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
        CommandPanelLayout.lines(Array(keys.prefix(count)), cells: cells)
          .map(\.count)
      }
    #expect(counts == [[5, 4, 4, 4, 4], [9, 8, 8], [5, 5, 5, 5, 5], [13, 12], [4, 4, 4, 4, 3, 3, 3]])
  }

  @Test("a cell of the panel shares its width inside its padding, never over the most, never under a key's")
  func panelCell() {
    let inside = 300 + KeyRowLayout.padding * 2
    #expect(CommandPanelLayout.cell(width: inside, key: key, across: 5) == 60)
    #expect(CommandPanelLayout.cell(width: 1, key: key, across: 5) == cell)
    #expect(CommandPanelLayout.cell(width: 2000, key: key, across: 5) == key * KeyRowLayout.panelCellMost)
  }

  @Test("the panel is as wide as the row on a folded Duo, and on an iPhone SE at the largest text")
  func panelAcrossTheRow() {
    for (width, key): (CGFloat, CGFloat) in [(450, key), (359, KeyRowLayout.keyMost)] {
      let panel = CommandPanelLayout([items(8)], width: width, key: key, room: 600, title: 40)
      #expect(panel.width == width - KeyRowLayout.padding * 2)
    }
  }

  @Test("the panel's lines scroll in the room left under its title only where they don't all fit, none in no room")
  func panelScroll() {
    let line = CommandPanelLayout.line(key: key)
    let title: CGFloat = 40
    let whole = line * 9 + title + KeyRowLayout.padding * 2
    #expect(CommandPanelLayout.scroll(height: line * 9, room: whole, title: title) == nil)
    let short = CommandPanelLayout.scroll(height: line * 9, room: whole - 1, title: title) ?? .zero
    #expect(abs(short - (line * 9 - 1)) < 0.001)
    #expect(CommandPanelLayout.scroll(height: line * 9, room: title, title: title) == .zero)
  }

  @Test("a phone's panel holds four cells across, a wide row's no more, and one at least")
  func panelColumns() {
    #expect(CommandPanelLayout.columns(width: 386, key: key) == 4)
    #expect(CommandPanelLayout.columns(width: 1180, key: key) == KeyRowLayout.panelColumnsMost)
    #expect(CommandPanelLayout.columns(width: 1, key: key) == 1)
  }

  @Test("a panel of one command is one line")
  func oneCommandPanel() {
    #expect(CommandPanelLayout.lines([KeyRowKey.customize], cells: 8) == [[.customize]])
  }

  @Test("with no commands the panel has no lines, no width, and nothing scrolls")
  func empty() {
    let layout = CommandPanelLayout([], width: 386, key: key, room: 600, title: 40)
    #expect(layout.groups.isEmpty)
    #expect(layout.width == .zero)
    #expect(layout.scrolling == .none)
  }

  @Test("in one column the commands, and so the title over them, take all the room there is")
  func panelOneColumn() {
    let large = KeyRowLayout.key * 1.4
    let width: CGFloat = 200
    let one = CommandPanelLayout([items(3)], last: true, width: width, key: large, room: .infinity, title: 0)
    #expect(one.groups.first?.count == 3)
    #expect(one.width == width - KeyRowLayout.padding * 2)
  }

  @Test("a panel at a phone's width lays out its lines, cells and width together")
  func phonePanel() {
    let layout = CommandPanelLayout([items(9)], width: 386, key: key, room: 600, title: 40)
    #expect(layout.groups.map { $0.map(\.count) } == [[3, 3, 3]])
    #expect(layout.cell == CommandPanelLayout.cell(width: 386, key: key, across: 3))
    #expect(layout.width == layout.cell * 3)
    #expect(layout.line == key * KeyRowLayout.panelLine)
    #expect(layout.scrolling == .none)
  }

  @Test("every command on fills its lines on a phone: two lines of four, a rule, two of four, a rule, and the last")
  func everyCommand() {
    let layout = CommandPanelLayout([items(8), items(8)], last: true, width: 386, key: key, room: 600, title: 40)
    #expect(layout.groups.map { $0.map(\.count) } == [[4, 4], [4, 4]])
    #expect(layout.width == 382)
    let height = CommandPanelLayout.height(lines: [2, 2], last: true, key: key)
    #expect(height == layout.line * 4 + KeyRowLayout.panelRule * 2 + key)
    #expect(CommandPanelLayout.height(lines: [2], last: false, key: key) == layout.line * 2)
  }

  @Test("the panel of commands covers the pad when it nearly does")
  func coversPad() {
    let own = CommandPanelLayout.height(lines: [2, 2], last: true, key: key) + 40 + KeyRowLayout.padding * 2
    let height = { (least: CGFloat, room: CGFloat) -> CGFloat in
      let groups = [self.items(8), self.items(8)]
      let panel = CommandPanelLayout(groups, last: true, width: 386, key: key, room: room, title: 40, least: least)
      let rules = KeyRowLayout.panelRule * 2
      return panel.line * 4 + (panel.last ?? .zero) + rules + 40 + KeyRowLayout.padding * 2
    }
    #expect(abs(height(own + 30, 700) - (own + 30)) < 0.001)
    // A pad shorter than the panel, or in plain sight over it, as on an iPad, leaves its height alone.
    #expect(height(own - 30, 700) == own)
    #expect(height(own + key, 700) == own)
    // Never past its room.
    #expect(abs(height(own + 30, own + 10) - (own + 10)) < 0.001)
  }

  @Test("the rules and the last line count toward what fits: a point short of them all, the lines scroll")
  func lastLineScrolls() {
    let title: CGFloat = 40
    let height = CommandPanelLayout.height(lines: [2, 2], last: true, key: key)
    let whole = height + title + KeyRowLayout.padding * 2
    let scrolling = [whole, whole - 1].map { room in
      CommandPanelLayout([items(8), items(8)], last: true, width: 386, key: key, room: room, title: title).scrolling
    }
    #expect(scrolling == [.none, .lines(height - 1)])
  }

  @Test("each group keeps the cells of the longest line, so a short group's commands stand under the first's")
  func shortGroup() {
    let layout = CommandPanelLayout([items(8), items(3)], width: 386, key: key, room: 600, title: 40)
    #expect(layout.groups.map { $0.map(\.count) } == [[4, 4], [3]])
    #expect(layout.width == layout.cell * 4)
  }

  @Test("with few commands over it the last line still has room for its name and keys side by side")
  func lastAlone() {
    let layout = CommandPanelLayout([], last: true, width: 386, key: key, room: 600, title: 40)
    #expect(layout.width == layout.cell * CGFloat(KeyRowLayout.panelLastCells))
    #expect(layout.width > key * 5)
  }

  @Test("room for every line scrolls nothing; a point less scrolls the lines under the title")
  func linesScroll() {
    let title: CGFloat = 40
    let line = CommandPanelLayout.line(key: key)
    let whole = line * 3 + title + KeyRowLayout.padding * 2
    #expect(CommandPanelLayout([items(9)], width: 386, key: key, room: whole, title: title).scrolling == .none)
    let short = CommandPanelLayout([items(9)], width: 386, key: key, room: whole - 1, title: title)
    guard case .lines(let height) = short.scrolling else {
      Issue.record("the lines didn't scroll")
      return
    }
    #expect(abs(height - (line * 3 - 1)) < 0.001)
  }

  @Test("room for the title and exactly one line scrolls the lines; just below that, the title scrolls with them")
  func titleScrolls() {
    let title: CGFloat = 40
    let line = CommandPanelLayout.line(key: key)
    let one = line + title + KeyRowLayout.padding * 2
    #expect(CommandPanelLayout([items(9)], width: 386, key: key, room: one, title: title).scrolling == .lines(line))
    let below = CommandPanelLayout([items(9)], width: 386, key: key, room: one - 1, title: title)
    #expect(below.scrolling == .all(one - 1 - KeyRowLayout.padding * 2))
    let none = CommandPanelLayout([items(9)], width: 386, key: key, room: 1, title: title)
    #expect(none.scrolling == .all(.zero))
  }

  @Test("while nothing scrolls every tile is told whole, wherever the viewport is")
  func toldWhole() {
    let layout = CommandPanelLayout([items(2)], width: 386, key: key, room: 600, title: 40)
    let tiles: [MacCommand: CGRect] = [
      .undo: CGRect(x: 0, y: 0, width: 90, height: 70),
      .copy: CGRect(x: 90, y: 0, width: 90, height: 70),
    ]
    #expect(layout.told(tiles, inSight: nil) == tiles)
    #expect(layout.told(tiles, inSight: CGRect(x: 0, y: 0, width: 1, height: 1)) == tiles)
  }

  @Test("while the lines scroll only what is in sight is told: a part of a tile, none of one hidden, none unmeasured")
  func toldInSight() {
    let layout = CommandPanelLayout([items(9)], width: 386, key: key, room: 120, title: 40)
    #expect(layout.scrolling != .none)
    let tiles: [MacCommand: CGRect] = [
      .undo: CGRect(x: 0, y: 0, width: 90, height: 70),
      .copy: CGRect(x: 0, y: 70, width: 90, height: 70),
      .paste: CGRect(x: 0, y: 140, width: 90, height: 70),
    ]
    let sight = CGRect(x: 0, y: 40, width: 300, height: 60)
    let told = layout.told(tiles, inSight: sight)
    #expect(
      told == [.undo: CGRect(x: 0, y: 40, width: 90, height: 30), .copy: CGRect(x: 0, y: 70, width: 90, height: 30)]
    )
    #expect(layout.told(tiles, inSight: nil).isEmpty)
  }
}
