import EchoModel

/// The keys row's keys as they show, on the row, in the list of every key, on the panel of the Mac's commands and in
/// Customize Keys: the person's keys card by card, each key's face, its VoiceOver words and, for a modifier, its latch;
/// on an iPhone Actions on the left; More, the arrows and the Keyboard key on the right side, and the shortcut keys
/// More swaps into the middle. Pure.
package enum KeyRowCapPresenter {
  /// The row's keys card by card: on an iPhone Actions first on the left, alone there unless the person pinned keys
  /// beside it, and not at all where they placed it among their own keys; the person's left and middle keys where
  /// they placed them, the shortcut keys More swaps into the middle, and on the right side More, which stands at the
  /// keys' end, and the tools' card's keys: the arrows unless hidden, and the Keyboard key unless a hardware keyboard
  /// is attached. An iPhone has no menu bar and its bar no room for the palette's button, so its row holds the way to
  /// the palette.
  ///
  /// - Parameters:
  ///   - choice: Where the person's keys stand.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached, which leaves the Keyboard key out.
  ///   - here: The device the row shows on.
  /// - Returns: The cards.
  package static func cards(_ choice: KeyRowChoice, hardwareKeyboard: Bool, here: Here = .iPad) -> KeyRowCards {
    let row = choice.row
    let placed = row.left + row.middle + row.more
    let actions = holdsActions(here) && !placed.contains(.palette)
    let left: [KeyRowKey] = (actions ? [.palette] : []) + row.left
    let tools: [KeyRowKey] = (row.arrows ? [.arrows] : []) + (hardwareKeyboard ? [] : [.keyboard])
    let right: [KeyRowKey] = [.more] + tools
    return KeyRowCards(left: left, middle: row.middle, right: right, shortcuts: row.more + [.allKeys])
  }

  /// Whether the row on this device holds the way to the palette: an iPhone's, as it has no menu bar and its bar no
  /// room for the palette's button; an iPad's bar and a Mac's menus hold it.
  ///
  /// - Parameter here: The device the row shows on.
  /// - Returns: Whether it does.
  package static func holdsActions(_ here: Here) -> Bool {
    switch here {
    case .iPhone: true
    case .mac, .iPad: false
    }
  }

  /// The row's state.
  ///
  /// - Parameters:
  ///   - shown: The modifiers' latches, whether the shortcut keys are swapped in, and whether the list of every key
  ///     is open.
  ///   - choice: Where the person's keys stand, and their own shortcuts.
  ///   - isEnabled: Whether its keys send.
  ///   - watching: What each key but Actions says to VoiceOver as the person watches, when it is drawn quiet, waiting
  ///     for control; nil otherwise.
  ///   - tip: The tip over it, if one shows. The panel of the Mac's commands opens in its place, so the row has none
  ///     while that is open.
  ///   - middleStart: The key first in view where the middle rests.
  ///   - nudges: Whether the middle slides once and back as it first scrolls.
  ///   - typing: Whether the on-screen keyboard shows, which the Keyboard key puts away.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached, when iPadOS shows no on-screen keyboard, so the
  ///     Keyboard key, which would do nothing, isn't in the row.
  ///   - line: Whether Line owns the edits, on with the keyboard up for a field that isn't a password field, when the
  ///     left card's and the middle's keys, which write the line or do nothing rather than edit the Mac, go quiet;
  ///     More, the arrows and the Keyboard key stay as they are.
  ///   - here: The device the row shows on, an iPhone's holding Actions on the left.
  /// - Returns: What the row draws.
  package static func state(
    _ shown: KeyRowDisplay,
    choice: KeyRowChoice = KeyRowChoice(),
    isEnabled: Bool,
    watching: String? = nil,
    tip: KeyRowTip? = nil,
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false,
    typing: Bool = false,
    hardwareKeyboard: Bool = false,
    line: Bool = false,
    here: Here = .iPad
  ) -> KeyRowState {
    let cards = Self.cards(choice, hardwareKeyboard: hardwareKeyboard, here: here)
    let actsOnTheMac = choice.row.left + choice.row.middle
    // Whether ⌘ offers the commands follows the person's choice as it is now, which Settings may have changed since
    // the row's last press.
    var shown = shown
    shown.offersCommands = !choice.panelCommands.isEmpty
    return KeyRowState(
      caps: (cards.left + cards.middle + cards.right + cards.shortcuts)
        .map { key in
          var cap = cap(key, shown, shortcuts: choice.shortcuts, typing: typing)
          cap.quiet = line && actsOnTheMac.contains(key)
          if let watching, key != .palette {
            cap.quiet = true
            cap.hint = watching
            cap.commands = nil
          }
          return cap
        },
      left: cards.left,
      middle: cards.middle,
      right: cards.right,
      shortcuts: cards.shortcuts,
      swapped: shown.swapped,
      allKeys: shown.allKeys ? allKeys(choice) : nil,
      tip: shown.commands == nil ? tip : nil,
      isEnabled: isEnabled,
      middleStart: middleStart,
      nudges: nudges,
      panel: shown.commands.map { commands in
        CommandPanelState(
          title: KeyRowKeyWords.commands,
          items: commands.map(commandItem),
          under: shown.under,
          close: KeyRowKeyWords.closeCommands
        )
      }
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
      AllKeysSection(title: KeyRowKeyWords.favorites, keys: caps(favorites)),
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
      sections: sections.filter { !$0.keys.isEmpty },
      favorites: favorites,
      addFavorite: KeyRowKeyWords.addFavorite,
      removeFavorite: KeyRowKeyWords.removeFavorite,
      customize: KeyRowEditorWords.menuItem,
      done: KeyRowKeyWords.done
    )
  }

  // The Mac's own keys the list of every key holds.
  private static let allKeysMac: [KeyRowKey] = [
    .spotlight, .missionControl, .appWindows, .showDesktop, .apps, .notificationCenter,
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
    let modifiers = RowShortcutRules.modifiers.filter { chord.modifiers.contains($0.modifier) }
      .map { look($0.key).1 }
    let written = MacCommandKeys.written(command)
    let key = chord.letter.map { $0.uppercased() } ?? KeyRowKeyWords.tab
    let spoken = modifiers + [key]
    return CommandPanelState.Item(
      command: command,
      name: MacMenuWords.command(command),
      keys: written,
      spoken: spoken.joined(separator: " "),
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

  /// A shortcut's keys as VoiceOver reads them, each by its name: "Option Shift Command Delete".
  ///
  /// - Returns: Their names.
  package static func spoken(_ shortcut: RowShortcut) -> String {
    (RowShortcutRules.modifiers.filter { shortcut.modifiers.contains($0.modifier) }
      .map(\.key) + [shortcut.key])
      .map { look($0).1 }
      .joined(separator: " ")
  }

  // One key as it shows: a modifier with its latch, More on while the shortcut keys are swapped in, a command with its
  // keys, the joystick with its four arrows, and a system action's key with its gesture.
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
        face: .word(shortcut.map(RowShortcutRules.keys) ?? ""),
        name: shortcut.map(RowShortcutRules.name) ?? "",
        value: shortcut.map(spoken)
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
      cap.value = shown.swapped ? KeyRowKeyWords.shortcutsShown : KeyRowKeyWords.shortcutsHidden
      cap.isOn = shown.swapped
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
    case .function(let number): (.word(KeyRowKeyWords.function(number)), KeyRowKeyWords.function(number))
    case .forwardDelete: (.symbol(KeyRowSymbols.forwardDelete), KeyRowKeyWords.forwardDelete)
    case .home: (.symbol(KeyRowSymbols.home), KeyRowKeyWords.home)
    case .end: (.symbol(KeyRowSymbols.end), KeyRowKeyWords.end)
    case .pageUp: (.pageArrow(up: true), KeyRowKeyWords.pageUp)
    case .pageDown: (.pageArrow(up: false), KeyRowKeyWords.pageDown)
    case .switchApps: (.symbol(KeyRowSymbols.switchApps), KeyRowKeyWords.switchApps)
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
    case .macCommand(let command): (.symbol(KeyRowSymbols.command(command)), MacMenuWords.command(command))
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
