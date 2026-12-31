import EchoModel
import EchoWire

/// The keys row's keys as they show, on the row, in the list of every key, on the panel of the Mac's commands and in
/// Customize Keys: the person's keys card by card, each key's face, its VoiceOver words and, for a modifier, its latch;
/// Actions and the microphone on the left; More, the arrows and the Keyboard key on the right side, and the shortcut
/// keys More swaps into the middle. Pure.
package enum KeyRowCapPresenter {
  /// The row's keys card by card: the person's left keys, with the microphone after Actions, and their middle keys
  /// where they placed them, the shortcut keys More swaps into the middle, and on the right side More, which stands at
  /// the keys' end, and the tools' card's keys: the arrows unless hidden, and the Keyboard key unless a hardware
  /// keyboard is attached. At full screen's sides the keys the person has with the tools stand over More.
  ///
  /// - Parameters:
  ///   - choice: Where the person's keys stand.
  ///   - place: Whether they show on the row or at full screen's sides.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached, which leaves the Keyboard key out.
  /// - Returns: The cards.
  package static func cards(
    _ choice: KeyRowChoice,
    at place: KeysPlace = .row,
    hardwareKeyboard: Bool
  ) -> KeyRowCards {
    let row = choice.row(at: place)
    let tools: [KeyRowKey] = [.more] + (row.arrows ? [.arrows] : []) + (hardwareKeyboard ? [] : [.keyboard])
    let withTools: [KeyRowKey] =
      switch place {
      case .row: []
      case .sides: row.left.filter { $0 != .palette }
      }
    return KeyRowCards(
      left: left(row)
        .filter { !withTools.contains($0) },
      middle: row.middle,
      right: withTools + tools,
      shortcuts: choice.row.more + [.allKeys]
    )
  }

  /// The left card's keys: the person's, and the microphone right after Actions, or at the card's end where Actions
  /// stands elsewhere.
  ///
  /// - Parameter row: Where the person's keys stand.
  /// - Returns: The keys, in order.
  package static func left(_ row: KeyRowArrangement) -> [KeyRowKey] {
    var left = row.left
    let actions = left.firstIndex(of: .palette)
    left.insert(.talk, at: actions.map { $0 + 1 } ?? left.endIndex)
    return left
  }

  /// The row's state.
  ///
  /// - Parameters:
  ///   - shown: The modifiers' latches, whether the shortcut keys are swapped in, and whether the list of every key
  ///     is open.
  ///   - choice: Where the person's keys stand, and their own shortcuts.
  ///   - place: Whether they show on the row or at full screen's sides.
  ///   - isEnabled: Whether its keys send.
  ///   - tip: The tip about its keys, if one shows.
  ///   - middleStart: The key first in view where the middle rests.
  ///   - nudges: Whether the middle slides once and back as it first scrolls.
  ///   - typing: Whether the on-screen keyboard shows, which the Keyboard key puts away.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached, when iPadOS shows no on-screen keyboard, so the
  ///     Keyboard key, which would do nothing, isn't in the row.
  ///   - line: Whether Line owns the edits, on with the keyboard up for a field that isn't a password field, when the
  ///     person's keys on the left and in the middle, which write the line or do nothing rather than edit the Mac, go
  ///     quiet; Actions, Windows, the microphone, More, the arrows and the Keyboard key stay as they are.
  ///   - windows: The card of the Mac's windows; nil while it is closed.
  ///   - talk: The person talking to type, in the keys' place; nil while they don't.
  /// - Returns: What the row draws.
  package static func state(
    _ shown: KeyRowDisplay,
    choice: KeyRowChoice = KeyRowChoice(),
    at place: KeysPlace = .row,
    isEnabled: Bool,
    tip: KeyRowTip? = nil,
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false,
    typing: Bool = false,
    hardwareKeyboard: Bool = false,
    line: Bool = false,
    windows: WindowCardState? = nil,
    talk: TalkState? = nil
  ) -> KeyRowState {
    let cards = Self.cards(choice, at: place, hardwareKeyboard: hardwareKeyboard)
    let row = choice.row(at: place)
    let actsOnTheMac = (row.left + row.middle)
      .filter { $0 != .palette && $0 != .windows }
    // Whether ⌘ offers the commands follows the person's choice as it is now, which Settings may have changed since
    // the row's last press.
    var shown = shown
    shown.offersCommands = !choice.panelCommands.isEmpty
    return KeyRowState(
      caps: (cards.left + cards.middle + cards.right + cards.shortcuts)
        .map { key in
          var cap = cap(key, shown, shortcuts: choice.shortcuts, typing: typing)
          cap.quiet = line && actsOnTheMac.contains(key)
          return cap
        },
      left: cards.left,
      middle: cards.middle,
      right: cards.right,
      shortcuts: cards.shortcuts,
      swapped: shown.swapped,
      allKeys: shown.allKeys ? allKeys(choice) : nil,
      tip: tip,
      isEnabled: isEnabled,
      middleStart: middleStart,
      nudges: nudges,
      panel: shown.commands.map { panel($0, under: shown.under) },
      windows: windows,
      talk: talk
    )
  }

  // The panel of the Mac's commands with `commands` on it, in their groups, Quit App apart from them.
  private static func panel(_ commands: [MacCommand], under: MacCommand?) -> CommandPanelState {
    let groups = [KeyRowCommands.editing, KeyRowCommands.windows]
      .map { commands.filter($0.contains) }
    return CommandPanelState(
      title: KeyRowKeyWords.commands,
      groups: groups.filter { !$0.isEmpty }
        .map { $0.map(commandItem) },
      last: commands.contains(.quitApp) ? commandItem(.quitApp) : nil,
      under: under,
      close: KeyRowKeyWords.closeCommands
    )
  }

  /// The list of every key, as All Keys opens it: the person's favorites, then the Mac's commands, the Mac's own keys,
  /// the keys that move through a document and the F-keys of a Mac's keyboard, each as the row shows it.
  ///
  /// - Parameter choice: Where the person's keys stand, and their own shortcuts.
  /// - Returns: The list.
  package static func allKeys(_ choice: KeyRowChoice) -> AllKeysState {
    let favorites = choice.row.more
    let caps = { (keys: [KeyRowKey]) in
      keys.map { cap($0, shortcuts: choice.shortcuts) }
    }
    let sections = [
      AllKeysSection(title: KeyRowKeyWords.favorites, keys: caps(favorites), add: KeyRowKeyWords.addKeys),
      AllKeysSection(title: KeyRowKeyWords.commandKeys, keys: caps(KeyRowCatalog.commands)),
      AllKeysSection(title: KeyRowKeyWords.macKeys, keys: caps(allKeysMac)),
      AllKeysSection(title: KeyRowKeyWords.movingKeys, keys: caps(allKeysMoving)),
      AllKeysSection(
        title: KeyRowKeyWords.functionKeys,
        keys: caps(Array(KeyRowCatalog.functionKeys.prefix(macFunctionKeys)))
      ),
    ]
    return AllKeysState(
      title: KeyRowKeyWords.allKeys,
      sections: sections,
      favorites: favorites,
      addFavorite: KeyRowKeyWords.addFavorite,
      removeFavorite: KeyRowKeyWords.removeFavorite,
      addHint: KeyRowKeyWords.addKeysHint,
      close: KeyRowKeyWords.closeAllKeys
    )
  }

  // The Mac's own keys the list of every key holds.
  private static let allKeysMac: [KeyRowKey] = [
    .switchApps, .windows, .lastWindow, .spotlight, .missionControl, .appWindows, .showDesktop, .apps,
    .notificationCenter,
  ]
  // The keys that move through a document the list of every key holds.
  private static let allKeysMoving: [KeyRowKey] = [.forwardDelete, .home, .end, .pageUp, .pageDown]
  // How many F-keys the list of every key holds, as a Mac's keyboard has.
  private static let macFunctionKeys = 12

  /// One of the Mac's commands as the panel over the pad and Customize Keys show it: its name, its keys as a Mac's menu
  /// writes them and as VoiceOver reads them, and its symbol.
  ///
  /// - Parameter command: The command.
  /// - Returns: Its item.
  package static func commandItem(_ command: MacCommand) -> CommandPanelState.Item {
    let chord = MacCommandKeys.chord(command)
    return CommandPanelState.Item(
      command: command,
      name: KeyRowKeyWords.macCommand(command),
      keys: MacCommandKeys.written(command),
      spoken: spoken(chord.key, with: chord.modifiers),
      symbol: KeyRowSymbols.command(command)
    )
  }

  /// A key as it shows at rest, nothing latched, as Customize Keys lists it.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - shortcuts: The person's own shortcuts, one of which it may be.
  /// - Returns: Its face and name.
  package static func cap(_ key: KeyRowKey, shortcuts: [RowShortcut]) -> KeyRowCap {
    cap(key, KeyRowDisplay(), shortcuts: shortcuts, typing: false)
  }

  // A key with modifiers held as VoiceOver reads them, each by its name: "Option Shift Command Delete".
  private static func spoken(_ key: KeyRowKey, with modifiers: Modifiers) -> String {
    (RowShortcutRules.modifiers.filter { modifiers.contains($0.modifier) }
      .map(\.key) + [key])
      .map { look($0).1 }
      .joined(separator: " ")
  }

  // One key as it shows: a modifier with its latch, More on while the shortcut keys are swapped in and Windows while
  // its card is open, a command with its keys, the joystick with its four arrows, and a system action's key with its
  // gesture.
  private static func cap(
    _ key: KeyRowKey,
    _ shown: KeyRowDisplay,
    shortcuts: [RowShortcut],
    typing: Bool
  ) -> KeyRowCap {
    if case .shortcut(let id) = key {
      let shortcut = shortcuts.first { $0.id == id }
      return KeyRowCap(
        key: key,
        face: shortcut.map(RowShortcutRules.shown) ?? .word(""),
        name: shortcut.map(RowShortcutRules.name) ?? "",
        value: shortcut.map { spoken($0.key, with: $0.modifiers) }
      )
    }
    if case .macCommand(let command) = key {
      let item = commandItem(command)
      return KeyRowCap(key: key, face: .symbol(item.symbol), name: item.name, value: item.spoken, keys: item.keys)
    }
    let (face, name) = look(key)
    var cap = KeyRowCap(key: key, face: face, name: name, hint: KeyRowKeyWords.hint(key))
    if key.isModifier {
      let latch = shown.latches[key] ?? .off
      cap.latch = latch
      cap.value = value(latch)
    }
    // Holding ⌘ shows the Mac's commands only while any is on: with none, VoiceOver neither hints at it nor offers it.
    if key == .command {
      cap.commands = shown.offersCommands ? KeyRowKeyWords.showCommands : nil
      cap.hint = shown.offersCommands ? cap.hint : nil
    }
    if key == .keyboard, typing {
      cap.face = .symbol(KeyRowSymbols.hideKeyboard)
      cap.name = KeyRowKeyWords.hideKeyboard
    }
    if key == .more {
      cap.value = shown.swapped ? KeyRowKeyWords.shown : KeyRowKeyWords.hidden
      cap.isOn = shown.swapped
    }
    if key == .windows {
      cap.value = shown.windows ? KeyRowKeyWords.shown : KeyRowKeyWords.hidden
      cap.isOn = shown.windows
    }
    if key == .arrows {
      cap.parts = [KeyRowKey.up, .down, .left, .right]
        .map { Self.cap($0, shown, shortcuts: shortcuts, typing: false) }
    }
    return cap
  }

  // What a key shows on its face, and what VoiceOver calls it.
  private static func look(_ key: KeyRowKey) -> (KeyRowFace, String) {
    switch key {
    case .escape: (.symbol(KeyRowSymbols.escape), KeyRowKeyWords.escape)
    case .tab: (.symbol(KeyRowSymbols.tab), KeyRowKeyWords.tab)
    case .space: (.symbol(KeyRowSymbols.space), KeyRowKeyWords.space)
    case .returnKey: (.symbol(KeyRowSymbols.returnKey), KeyRowKeyWords.returnKey)
    case .delete: (.symbol(KeyRowSymbols.delete), KeyRowKeyWords.delete)
    case .control: (.symbol(KeyRowSymbols.control), KeyRowKeyWords.control)
    case .option: (.symbol(KeyRowSymbols.option), KeyRowKeyWords.option)
    case .command: (.symbol(KeyRowSymbols.command), KeyRowKeyWords.command)
    case .shift: (.symbol(KeyRowSymbols.shift), KeyRowKeyWords.shift)
    case .left: (.symbol(KeyRowSymbols.left), KeyRowKeyWords.left)
    case .right: (.symbol(KeyRowSymbols.right), KeyRowKeyWords.right)
    case .up: (.symbol(KeyRowSymbols.up), KeyRowKeyWords.up)
    case .down: (.symbol(KeyRowSymbols.down), KeyRowKeyWords.down)
    case .arrows: (.arrows, KeyRowKeyWords.arrows)
    case .paste: (.symbol(KeyRowSymbols.paste), KeyRowKeyWords.paste)
    case .more: (.more, KeyRowKeyWords.more)
    case .keyboard: (.symbol(KeyRowSymbols.keyboard), KeyRowKeyWords.showKeyboard)
    case .talk: (.symbol(KeyRowSymbols.microphone), KeyRowKeyWords.talk)
    case .function(let number): (.word(KeyRowKeyWords.function(number)), KeyRowKeyWords.function(number))
    case .forwardDelete: (.symbol(KeyRowSymbols.forwardDelete), KeyRowKeyWords.forwardDelete)
    case .home: (.symbol(KeyRowSymbols.home), KeyRowKeyWords.home)
    case .end: (.symbol(KeyRowSymbols.end), KeyRowKeyWords.end)
    case .pageUp: (.pageArrow(up: true), KeyRowKeyWords.pageUp)
    case .pageDown: (.pageArrow(up: false), KeyRowKeyWords.pageDown)
    case .switchApps: (.symbol(KeyRowSymbols.switchApps), KeyRowKeyWords.switchApps)
    case .windows: (.symbol(KeyRowSymbols.windows), WindowCardWords.title)
    case .lastWindow: (.symbol(KeyRowSymbols.lastWindow), KeyRowKeyWords.lastWindow)
    case .spotlight: (.symbol(KeyRowSymbols.spotlight), KeyRowKeyWords.spotlight)
    case .missionControl: (.symbol(KeyRowSymbols.missionControl), KeyRowKeyWords.missionControl)
    case .appWindows: (.symbol(KeyRowSymbols.appWindows), KeyRowKeyWords.appWindows)
    case .showDesktop: (.symbol(KeyRowSymbols.showDesktop), KeyRowKeyWords.showDesktop)
    case .apps: (.symbol(KeyRowSymbols.apps), KeyRowKeyWords.apps)
    case .notificationCenter: (.symbol(KeyRowSymbols.notificationCenter), KeyRowKeyWords.notificationCenter)
    case .desktopLeft: (.symbol(KeyRowSymbols.desktopLeft), KeyRowKeyWords.desktopLeft)
    case .desktopRight: (.symbol(KeyRowSymbols.desktopRight), KeyRowKeyWords.desktopRight)
    case .lookUp: (.symbol(KeyRowSymbols.lookUp), KeyRowKeyWords.lookUp)
    case .customize: (.symbol(KeyRowSymbols.customize), KeyRowKeyWords.customize)
    case .palette: (.symbol(KeyRowSymbols.palette), PaletteWords.title)
    case .allKeys: (.symbol(KeyRowSymbols.allKeys), KeyRowKeyWords.allKeys)
    case .macCommand(let command): (.symbol(KeyRowSymbols.command(command)), KeyRowKeyWords.macCommand(command))
    case .character: (.word(RowShortcutRules.face(key)), RowShortcutRules.face(key))
    case .shortcut: (.word(""), "")
    }
  }

  // What VoiceOver reads after a modifier's name.
  private static func value(_ latch: Latch) -> String {
    switch latch {
    case .off: KeyRowKeyWords.off
    case .once: KeyRowKeyWords.once
    case .locked: KeyRowKeyWords.locked
    case .held: KeyRowKeyWords.held
    }
  }
}
