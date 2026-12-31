import EchoModel
import EchoWire
import Testing

@testable import EchoFront

struct KeyRowCapPresenterTests {
  private func cap(_ key: KeyRowKey, in state: KeyRowState) throws -> KeyRowCap {
    try #require(state.caps([key]).first)
  }

  @Test("More is four squares, filled while the shortcut keys show, and reads whether they do")
  func moreSwaps() throws {
    let closed = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    #expect(try cap(.more, in: closed).value == "Hidden")
    #expect(try cap(.more, in: closed).face == .more)
    #expect(try !cap(.more, in: closed).isOn)
    let open = KeyRowCapPresenter.state(KeyRowDisplay(swapped: true), isEnabled: true)
    #expect(try cap(.more, in: open).name == "More Keys")
    #expect(try cap(.more, in: open).value == "Shown")
    #expect(try cap(.more, in: open).isOn)
    #expect(open.swapped)
    #expect(open.middle == closed.middle)
  }

  @Test("on the swapped row All Keys shows a list and no key's glyph shows twice, More's squares among them")
  func swappedGlyphsDiffer() throws {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(swapped: true), isEnabled: true)
    let symbols = state.caps(state.shortcuts + state.right)
      .compactMap { cap -> String? in
        guard case .symbol(let name) = cap.face else {
          return nil
        }
        return name
      }
    #expect(try cap(.allKeys, in: state).face == .symbol("list.bullet"))
    #expect(try cap(.allKeys, in: state).name == "All Keys")
    #expect(try cap(.more, in: state).face == .more)
    #expect(Set(symbols).count == symbols.count)
    #expect(!symbols.contains("square.grid.2x2"))
  }

  @Test("Paste is a key like the others, its glyph on its face and its name read")
  func pasteKey() throws {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    #expect(try cap(.paste, in: state).face == .symbol(KeyRowSymbols.paste))
    #expect(try cap(.paste, in: state).name == "Paste")
    let hint = "Pastes what you copied on this device, never what was copied on the other one"
    #expect(try cap(.paste, in: state).hint == hint)
  }

  @Test("every key Apple draws a symbol for shows it, with words only for the F-keys")
  func oneSetOfSymbols() {
    let expected: [KeyRowKey: String] = [
      .escape: KeyRowSymbols.escape, .tab: KeyRowSymbols.tab, .space: KeyRowSymbols.space,
      .returnKey: KeyRowSymbols.returnKey, .delete: KeyRowSymbols.delete, .forwardDelete: KeyRowSymbols.forwardDelete,
      .control: KeyRowSymbols.control, .option: KeyRowSymbols.option, .shift: KeyRowSymbols.shift,
      .command: KeyRowSymbols.command, .paste: KeyRowSymbols.paste, .home: KeyRowSymbols.home,
      .end: KeyRowSymbols.end,
    ]
    for (key, symbol) in expected {
      #expect(KeyRowCapPresenter.cap(key, shortcuts: []).face == .symbol(symbol))
    }
    #expect(KeyRowCapPresenter.cap(.function(5), shortcuts: []).face == .word("F5"))
    #expect(KeyRowSymbols.home == "arrow.up.to.line")
    #expect(KeyRowSymbols.end == "arrow.down.to.line")
  }

  @Test("each modifier reads its latch, and is drawn with it")
  func latchValues() throws {
    let latches: [KeyRowKey: Latch] = [.control: .off, .option: .once, .command: .locked, .shift: .held]
    let state = KeyRowCapPresenter.state(KeyRowDisplay(latches: latches), isEnabled: true)
    let values = try [KeyRowKey.control, .option, .command, .shift].map { try cap($0, in: state).value }
    #expect(values == ["Off", "On for the next key", "Locked", "Held"])
    #expect(try cap(.command, in: state).latch == .locked)
    #expect(try cap(.escape, in: state).latch == nil)
  }

  @Test("the arrows' joystick offers the four arrows, each by its name, and hints how VoiceOver presses one")
  func joystickArrows() throws {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    let joystick = try cap(.arrows, in: state)
    #expect(joystick.parts.map(\.key) == [.up, .down, .left, .right])
    #expect(joystick.parts.map(\.name) == ["Up Arrow", "Down Arrow", "Left Arrow", "Right Arrow"])
    #expect(joystick.hint == KeyRowKeyWords.hint(.arrows))
    #expect(joystick.hint != nil)
  }

  @Test("the shortcut keys are Undo, Copy, Select All, Find, Switch App, Spotlight and Screenshot, then All Keys")
  func shortcutKeys() {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: false)
    let favorites: [KeyRowKey] = [
      .macCommand(.undo), .macCommand(.copy), .macCommand(.selectAll), .macCommand(.find), .macCommand(.switchApp),
      .spotlight, .macCommand(.screenshot),
    ]
    #expect(state.shortcuts == favorites + [.allKeys])
    #expect(state.caps(state.shortcuts).count == state.shortcuts.count)
    #expect(!state.isEnabled)
  }

  @Test("a shortcut key shows its command's symbol, reads its name and keys, and its callout shows them, as Undo ⌘Z")
  func commandCap() throws {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    let undo = try cap(.macCommand(.undo), in: state)
    #expect(undo.face == .symbol(KeyRowSymbols.command(.undo)))
    #expect(undo.name == "Undo")
    #expect(undo.keys == "⌘Z")
    #expect(undo.value == "Command Z")
    let shot = try cap(.macCommand(.screenshot), in: state)
    #expect(shot.keys == "⇧⌘4")
    #expect(try cap(.allKeys, in: state).name == "All Keys")
  }

  @Test("Windows is lit while its card is open, and stays plain while Line owns the edits, as it acts here")
  func windowsKey() throws {
    let row = KeyRowArrangement(left: [.palette, .windows], middle: [.lastWindow], more: [], arrows: true)
    let choice = KeyRowChoice(arrangement: row)
    let closed = KeyRowCapPresenter.state(KeyRowDisplay(), choice: choice, isEnabled: true, line: true)
    let open = KeyRowCapPresenter.state(KeyRowDisplay(windows: true), choice: choice, isEnabled: true)
    #expect(try !cap(.windows, in: closed).isOn && cap(.windows, in: open).isOn)
    #expect(try cap(.windows, in: closed).value == "Hidden" && cap(.windows, in: open).value == "Shown")
    #expect(try !cap(.windows, in: closed).quiet && cap(.lastWindow, in: closed).quiet)
  }

  @Test("the list of every key shows only while open: favorites, commands, the Mac's keys, moving keys and F1 to F12")
  func allKeysList() throws {
    let closed = KeyRowCapPresenter.state(KeyRowDisplay(swapped: true), isEnabled: true)
    #expect(closed.allKeys == nil)
    let state = KeyRowCapPresenter.state(KeyRowDisplay(swapped: true, allKeys: true), isEnabled: true)
    let list = try #require(state.allKeys)
    #expect(list.title == "All Keys")
    #expect(list.sections.map(\.title) == ["Favorites", "Commands", "Mac", "Moving", "Function Keys"])
    #expect(list.sections[0].keys.map(\.key) == KeyRowCatalog.standard.more)
    #expect(list.sections[1].keys.map(\.key) == KeyRowCommands.catalog.map(KeyRowKey.macCommand))
    let mac: [KeyRowKey] = [
      .switchApps, .windows, .lastWindow, .spotlight, .missionControl, .appWindows, .showDesktop, .apps,
      .notificationCenter,
    ]
    #expect(list.sections[2].keys.map(\.key) == mac)
    #expect(list.sections[3].keys.map(\.key) == [.forwardDelete, .home, .end, .pageUp, .pageDown])
    let functions = (1...12)
      .map(KeyRowKey.function)
    #expect(list.sections[4].keys.map(\.key) == functions)
    #expect(list.favorites == KeyRowCatalog.standard.more)
  }

  @Test("the panel shows the commands that edit, then the rest, no empty group, and Quit App apart from them")
  func panelGroups() throws {
    var shown = KeyRowDisplay()
    shown.commands = [.undo, .find, .newTab, .screenshot, .quitApp]
    let panel = try #require(KeyRowCapPresenter.state(shown, isEnabled: true).panel)
    #expect(panel.groups.map { $0.map(\.command) } == [[.undo, .find], [.newTab, .screenshot]])
    #expect(panel.last?.command == .quitApp)
    shown.commands = [.minimize]
    let one = try #require(KeyRowCapPresenter.state(shown, isEnabled: true).panel)
    #expect(one.groups.map { $0.map(\.command) } == [[.minimize]])
    #expect(one.last == nil)
  }

  @Test("the panel of the Mac's commands and the list of every key share one list of commands and their words")
  func commandsShared() throws {
    let list = KeyRowCapPresenter.allKeys(KeyRowChoice())
    let listed = list.sections[1].keys
    let items = KeyRowCommands.catalog.map(KeyRowCapPresenter.commandItem)
    #expect(listed.map(\.name) == items.map(\.name))
    #expect(listed.map(\.keys) == items.map(\.keys))
  }

  @Test("a command's name on a key is short enough for its tile, while the Mac's menu keeps the whole of it")
  func shortNames() {
    #expect(KeyRowCapPresenter.commandItem(.closeWindow).name == "Close Window")
    #expect(KeyRowCapPresenter.commandItem(.screenshotToolbar).name == "Capture Tools")
    #expect(MacMenuWords.command(.closeWindow) == "Close Tab or Window")
    #expect(MacMenuWords.command(.screenshotToolbar) == "Screenshot Toolbar")
  }

  @Test("with no favorites their group still stands first, with Add alone in it")
  func noFavorites() {
    let row = KeyRowArrangement(left: [], middle: [.tab], more: [], arrows: true)
    let list = KeyRowCapPresenter.allKeys(KeyRowChoice(arrangement: row))
    #expect(list.sections.first == AllKeysSection(title: "Favorites", keys: [], add: "Add"))
    let own = list.sections.dropFirst()
    #expect(own.allSatisfy { $0.add == nil && !$0.keys.isEmpty })
  }

  @Test("the standard row has Actions and Talk on the left, esc, tab, ⌃ ⌥ ⌘ ⇧ and Paste in the middle, Keyboard last")
  func standardParts() {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    #expect(state.left == [.palette, .talk])
    #expect(state.middle == [.escape, .tab, .control, .option, .command, .shift, .paste])
    #expect(state.right == [.more, .arrows, .keyboard])
  }

  @Test("with the arrows hidden the right card is More and the Keyboard, and More swaps in All Keys alone")
  func arrowsHidden() {
    let row = KeyRowArrangement(left: [.escape], middle: [.tab], more: [], arrows: false)
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), choice: KeyRowChoice(arrangement: row), isEnabled: true)
    #expect(state.right == [.more, .keyboard])
    #expect(state.shortcuts == [.allKeys])
    #expect(state.caps([.up]).isEmpty)
  }

  @Test("with a hardware keyboard attached the Keyboard key leaves the right card, as no on-screen keyboard would come")
  func hardwareKeyboard() {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true, hardwareKeyboard: true)
    #expect(state.right == [.more, .arrows])
  }

  @Test("a shortcut of the person's shows its keys on its face and reads its name with its keys' names")
  func shortcutCap() throws {
    let shortcut = RowShortcut(id: "a", name: "Undo Word", modifiers: .option, key: .delete)
    let row = KeyRowArrangement(left: [], middle: [.shortcut("a"), .tab], more: [], arrows: true)
    let choice = KeyRowChoice(arrangement: row, shortcuts: [shortcut])
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), choice: choice, isEnabled: true)
    let cap = try cap(.shortcut("a"), in: state)
    #expect(cap.face == .word("⌥⌫"))
    #expect(cap.name == "Undo Word")
    #expect(cap.value == "Option Delete")
  }

  @Test("where the middle rests and whether it slides once go to the row as they are")
  func restAndNudge() {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true, middleStart: .tab, nudges: true)
    #expect(state.middleStart == .tab)
    #expect(state.nudges)
  }

  @Test("Mission Control, App Windows and Notification Center say the gesture that does the same")
  func systemKeyHints() throws {
    let hinted = [KeyRowKey.missionControl, .appWindows, .notificationCenter]
      .map { KeyRowCapPresenter.cap($0, shortcuts: []).hint }
    let gestures = [
      "Or swipe up with three fingers on the screen", "Or swipe down with three fingers on the screen",
      "Or swipe in from the right edge with two fingers",
    ]
    #expect(hinted == gestures)
  }

  @Test("the Keyboard key shows the keyboard and reads Show Keyboard, and while it shows, the keyboard put away")
  func keyboardKey() throws {
    let hidden = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    #expect(try cap(.keyboard, in: hidden).face == .symbol(KeyRowSymbols.keyboard))
    #expect(try cap(.keyboard, in: hidden).name == "Show Keyboard")
    let shown = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true, typing: true)
    #expect(try cap(.keyboard, in: shown).face == .symbol(KeyRowSymbols.hideKeyboard))
    #expect(try cap(.keyboard, in: shown).name == "Hide Keyboard")
  }

  @Test("in Line the person's keys on the left and in the middle go quiet; Actions, More, the arrows and Keyboard stay")
  func quietKeysInLine() throws {
    let row = KeyRowArrangement(left: [.palette, .escape], middle: [.tab, .command], more: [], arrows: true)
    let choice = KeyRowChoice(arrangement: row)
    let live = KeyRowCapPresenter.state(KeyRowDisplay(), choice: choice, isEnabled: true, typing: true)
    #expect(live.caps.allSatisfy { !$0.quiet })
    let line = KeyRowCapPresenter.state(KeyRowDisplay(), choice: choice, isEnabled: true, typing: true, line: true)
    for key in [.escape] + line.middle {
      #expect(try cap(key, in: line).quiet)
    }
    for key in [.palette, .talk] + line.right {
      #expect(try !cap(key, in: line).quiet)
    }
  }

  @Test("⌘ offers VoiceOver no Show Commands and no hold hint while every command is turned off")
  func noShowCommandsWithoutCommands() throws {
    let shown = KeyRowDisplay()
    let on = KeyRowCapPresenter.state(shown, isEnabled: true)
    var none = KeyRowChoice()
    none.commands = []
    let off = KeyRowCapPresenter.state(shown, choice: none, isEnabled: true)
    #expect(try cap(.command, in: on).commands == KeyRowKeyWords.showCommands)
    #expect(try cap(.command, in: on).hint == KeyRowKeyWords.hint(.command))
    #expect(try cap(.command, in: off).commands == nil)
    #expect(try cap(.command, in: off).hint == nil)
  }

  @Test("a row that doesn't send keeps every cap as it is, latches and saved labels too, and only stops sending")
  func disabledKeepsCaps() {
    let trash = RowShortcut(id: "a", name: "", modifiers: [.option, .shift, .command], key: .delete)
    let row = KeyRowArrangement(left: [], middle: [.shortcut("a"), .shift], more: [], arrows: false)
    let choice = KeyRowChoice(arrangement: row, shortcuts: [trash])
    let latches: [KeyRowKey: Latch] = [.shift: .locked]
    let on = KeyRowCapPresenter.state(KeyRowDisplay(latches: latches), choice: choice, isEnabled: true)
    let off = KeyRowCapPresenter.state(KeyRowDisplay(latches: latches), choice: choice, isEnabled: false)
    #expect(off.caps == on.caps)
    #expect(!off.isEnabled)
    let saved = off.caps([.shortcut("a")])
    #expect(saved.map(\.face) == [.shortcut(modifiers: "⌥⇧⌘", key: "⌫")])
    #expect(saved.map(\.name) == ["⌥⇧⌘⌫"])
  }

  @Test("Actions stands on the left with the microphone to its right, each by its name, the tools' card as it was")
  func actionsOnTheLeft() throws {
    let state = KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
    #expect(state.left == [.palette, .talk])
    #expect(state.right == [.more, .arrows, .keyboard])
    #expect(try cap(.palette, in: state).face == .symbol(KeyRowSymbols.palette))
    #expect(try cap(.palette, in: state).name == "Actions")
    #expect(try cap(.talk, in: state).face == .symbol(KeyRowSymbols.microphone))
    #expect(try cap(.talk, in: state).name == "Talk")
    let hardware = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: true)
    #expect(hardware.left == [.palette, .talk])
    #expect(hardware.right == [.more, .arrows])
  }

  @Test("the left card has the person's keys in their order, the microphone after Actions, or last without it there")
  func leftAsPlaced() {
    for (left, shown) in [
      ([KeyRowKey.palette, .escape], [KeyRowKey.palette, .talk, .escape]), ([.escape], [.escape, .talk]), ([], [.talk]),
    ] {
      let more: [KeyRowKey] = left.contains(.palette) ? [] : [.palette]
      let row = KeyRowArrangement(left: left, middle: [.tab], more: more, arrows: false)
      let cards = KeyRowCapPresenter.cards(KeyRowChoice(arrangement: row), hardwareKeyboard: false)
      #expect(cards.left == shown)
      #expect(cards.right == [.more, .keyboard])
    }
  }

  @Test("at full screen's sides the person's keys with the tools stand over More, and More brings the row's favorites")
  func cardsAtSides() {
    let choice = KeyRowEditing.apply(.move(.command, to: .left, before: nil), to: KeyRowChoice(), at: .sides)
    let cards = KeyRowCapPresenter.cards(choice, at: .sides, hardwareKeyboard: false)
    #expect(cards.left == [.palette, .talk])
    #expect(cards.right == [.command, .more, .arrows, .keyboard])
    #expect(!cards.middle.contains(.command))
    #expect(cards.shortcuts == choice.row.more + [.allKeys])
  }
}
