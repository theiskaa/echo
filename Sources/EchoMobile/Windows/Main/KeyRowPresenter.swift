import EchoFront
import EchoLink
import EchoUI
import EchoWire

/// The keys row as it shows: the person's keys where they placed them, More, the arrows and the Keyboard key in the
/// right card, the shortcut keys More swaps into the middle, the person's favorites ending in All Keys, and the list
/// of every key All Keys opens; each key's face, its VoiceOver words and, for a modifier, its latch; the panel of the
/// Mac's commands while ⌘ held opened it; its tips, and the strip of typed text over it. Pure.
nonisolated enum KeyRowPresenter {
  /// The row's keys card by card: the person's left and middle keys where they placed them, the shortcut keys More
  /// swaps into the middle, and More, the arrows unless hidden, and the Keyboard key in the right card.
  ///
  /// - Parameters:
  ///   - choice: Where the person's keys stand.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached, which leaves the Keyboard key out.
  /// - Returns: The cards.
  static func cards(_ choice: KeyRowChoice, hardwareKeyboard: Bool) -> KeyRowCards {
    let row = choice.row
    let right: [KeyRowKey] = [.more] + (row.arrows ? [.arrows] : []) + (hardwareKeyboard ? [] : [.keyboard])
    return KeyRowCards(left: row.left, middle: row.middle, right: right, shortcuts: row.more + [.allKeys])
  }

  /// The row's state.
  ///
  /// - Parameters:
  ///   - shown: The modifiers' latches, whether the shortcut keys are swapped in, and whether the list of every key
  ///     is open.
  ///   - choice: Where the person's keys stand, and their own shortcuts.
  ///   - isEnabled: Whether its keys send.
  ///   - tip: The tip over it, if one shows.
  ///   - middleStart: The key first in view where the middle rests.
  ///   - nudges: Whether the middle slides once and back as it first scrolls.
  ///   - typing: Whether the on-screen keyboard shows, which the Keyboard key puts away.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached, when iPadOS shows no on-screen keyboard, so the
  ///     Keyboard key, which would do nothing, isn't in the row.
  ///   - line: Whether Line owns the edits, on with the keyboard up for a field that isn't a password field, when the
  ///     left card's and the middle's keys, which write the line or do nothing rather than edit the Mac, go quiet;
  ///     More, the arrows and the Keyboard key stay as they are.
  /// - Returns: What the row draws.
  static func state(
    _ shown: KeyRowPresses.Shown,
    choice: KeyRowChoice = KeyRowChoice(),
    isEnabled: Bool,
    tip: KeyRowTip? = nil,
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false,
    typing: Bool = false,
    hardwareKeyboard: Bool = false,
    line: Bool = false
  ) -> KeyRowState {
    let cards = Self.cards(choice, hardwareKeyboard: hardwareKeyboard)
    let actsOnTheMac = cards.left + cards.middle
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
      panel: shown.commands.map { commands in
        CommandPanelState(
          title: KeyRowWords.commands,
          items: commands.map(commandItem),
          under: shown.under,
          close: KeyRowWords.closeCommands
        )
      }
    )
  }

  /// The list of every key, as All Keys opens it: the person's favorites, then the Mac's commands, the Mac's own keys,
  /// the keys that move through a document and the F-keys of a Mac's keyboard, each as the row shows it.
  ///
  /// - Parameter choice: Where the person's keys stand, and their own shortcuts.
  /// - Returns: The list.
  static func allKeys(_ choice: KeyRowChoice) -> AllKeysState {
    let favorites = choice.row.more
    let caps = { (keys: [KeyRowKey]) in
      keys.map { cap($0, shortcuts: choice.shortcuts) }
    }
    let sections = [
      AllKeysSection(title: KeyRowWords.favorites, keys: caps(favorites)),
      AllKeysSection(title: KeyRowWords.commandKeys, keys: caps(KeyRowCatalog.commands)),
      AllKeysSection(title: KeyRowWords.macKeys, keys: caps(allKeysMac)),
      AllKeysSection(title: KeyRowWords.movingKeys, keys: caps(allKeysMoving)),
      AllKeysSection(
        title: KeyRowWords.functionKeys,
        keys: caps(Array(KeyRowCatalog.functionKeys.prefix(macFunctionKeys)))
      ),
    ]
    return AllKeysState(
      title: KeyRowWords.allKeys,
      sections: sections.filter { !$0.keys.isEmpty },
      favorites: favorites,
      addFavorite: KeyRowWords.addFavorite,
      removeFavorite: KeyRowWords.removeFavorite,
      customize: KeyRowEditorWords.menuItem,
      done: KeyRowWords.done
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
  static func commandItem(_ command: MacCommand) -> CommandPanelState.Item {
    let chord = MacCommandKeys.chord(command)
    let modifiers = RowShortcutRules.modifiers.filter { chord.modifiers.contains($0.modifier) }
      .map { look($0.key).1 }
    let written = MacCommandKeys.written(command)
    let key = chord.letter.map { $0.uppercased() } ?? KeyRowWords.tab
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
  static func cap(_ key: KeyRowKey, shortcuts: [RowShortcut]) -> KeyRowCap {
    cap(key, KeyRowPresses.Shown(), shortcuts: shortcuts, typing: false)
  }

  /// A shortcut's keys as VoiceOver reads them, each by its name: "Option Shift Command Delete".
  ///
  /// - Returns: Their names.
  static func spoken(_ shortcut: RowShortcut) -> String {
    (RowShortcutRules.modifiers.filter { shortcut.modifiers.contains($0.modifier) }
      .map(\.key) + [shortcut.key])
      .map { look($0).1 }
      .joined(separator: " ")
  }

  /// The tip about pasting without being asked.
  static let pasteTip = KeyRowTip(words: KeyRowWords.pasteTip, open: KeyRowWords.openSettings)
  /// The tip when the row's Paste sent nothing: why, and, unless the person can allow the read in Settings, the button
  /// that pastes what the Mac's own clipboard holds instead.
  ///
  /// - Parameters:
  ///   - miss: Why nothing went.
  ///   - here: This device.
  ///   - mac: The Mac's name.
  /// - Returns: The tip.
  static func pasteMissedTip(_ miss: PasteMiss, here: Here, mac: String) -> KeyRowTip {
    let words = ViewerWords.pasteMissed(miss, here: here, mac: mac)
    guard miss != .unreadable else {
      return KeyRowTip(words: words, open: KeyRowWords.openSettings)
    }
    return KeyRowTip(words: words, open: KeyRowWords.pasteFrom(mac), action: .pasteMacCopy)
  }

  /// The tip that says the middle's keys scroll, where Reduce Motion stops their slide.
  static let scrollTip = KeyRowTip(words: KeyRowWords.scrollTip, open: nil)

  /// The tip when a character typed wasn't sent, as with the modifiers on it would lock the Mac or log out of it.
  ///
  /// - Parameters:
  ///   - cut: What it would have done.
  ///   - modifiers: The modifiers on.
  ///   - mac: The Mac's name.
  /// - Returns: The tip.
  static func cutOffTip(_ cut: TextSending.CutOff, modifiers: Modifiers, mac: String) -> KeyRowTip {
    let keys = KeyCharacters.symbols(modifiers.intersection(.chord))
    return KeyRowTip(words: KeyRowWords.cutOff(cut, keys: keys, mac: mac), open: nil)
  }

  /// The typing row over the keys row: what waits, a line break or tab in it shown by its symbol, an input method's
  /// composition, the caret while the keyboard writes there, and the note, in the Mac's name, or what to remove before
  /// it can go; only while text is held or the keyboard is up, and a send that may not have reached the Mac stays in
  /// reach, apart, to edit again or discard. Its two circles are
  /// Insert and Insert and Return whether a line was written or words were spoken, one set of words for both, and
  /// they send only while input goes to the Mac. While the Mac's field is a password field, all of it is hidden and
  /// nothing sends.
  ///
  /// - Parameters:
  ///   - typed: What the row shows of what is typed.
  ///   - mac: The Mac's name.
  ///   - sending: Whether input goes to the Mac now.
  /// - Returns: The row; nil while it doesn't show.
  static func strip(_ typed: TypingShown, mac: String, sending: Bool) -> TypingStripState? {
    guard typed.shows else {
      return nil
    }
    let moved = typed.note == .moved
    let send = moved ? KeyRowWords.insertHere : KeyRowWords.insert
    let sendAndReturn = moved ? KeyRowWords.insertHereAndReturn : KeyRowWords.insertAndReturn
    guard !typed.secret else {
      return TypingStripState(
        waiting: "",
        composing: "",
        note: KeyRowWords.typedHidden(mac),
        send: send,
        sendAndReturn: sendAndReturn,
        canSend: false,
        discard: KeyRowWords.discard
      )
    }
    let note: String? =
      switch (typed.note, typed.problem) {
      case (.paused, _): KeyRowWords.typingPaused
      case (_, let problem?): KeyRowWords.draftProblem(problem)
      case (.moved, nil): KeyRowWords.typedMoved(mac)
      case (nil, nil): nil
      }
    let line = typed.line && typed.keyboardUp
    let modes = TypingStripModes(
      label: KeyRowWords.typingMode,
      live: KeyRowWords.live,
      line: KeyRowWords.line,
      lineOn: typed.line,
      canSwitch: !typed.drafts
    )
    let waiting = typed.beforeComposing + typed.composing + typed.afterComposing
    return TypingStripState(
      waiting: shown(typed.beforeComposing),
      composing: typed.composing,
      after: shown(typed.afterComposing),
      note: note,
      send: send,
      sendAndReturn: sendAndReturn,
      canSend: typed.sends && sending,
      attempts: typed.attempts.map { attempt in
        TypingStripAttempt(
          text: shown(attempt.text),
          detail: KeyRowWords.mayNotHaveReached(mac, returned: attempt.returned)
        )
      },
      edit: KeyRowWords.edit,
      discard: KeyRowWords.discard,
      canEdit: typed.edits,
      modes: typed.keyboardUp ? modes : nil,
      placeholder: line ? KeyRowWords.linePlaceholder(mac) : "",
      caret: typed.keyboardUp ? min(typed.caret ?? waiting.count, waiting.count) : nil
    )
  }

  // The strip's text with the keys it holds made visible on one line: a line break as ↵, a tab as ⇥.
  private static func shown(_ waiting: String) -> String {
    String(
      waiting.map { character -> Character in
        switch TextSending.key(character) {
        case KeyCode.returnKey: "↵"
        case KeyCode.tab: "⇥"
        default: character
        }
      }
    )
  }

  // One key as it shows: a modifier with its latch, More on while the shortcut keys are swapped in, a command with its
  // keys, the joystick with its four arrows, and a system action's key with its gesture.
  private static func cap(
    _ key: KeyRowKey,
    _ shown: KeyRowPresses.Shown,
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
    var cap = KeyRowCap(key: key, face: face, name: name, hint: KeyRowWords.hint(key))
    if key.isModifier {
      let latch = shown.latches[key] ?? .off
      cap.latch = latch
      cap.value = value(latch)
    }
    // Holding ⌘ shows the Mac's commands only while any is on: with none, VoiceOver neither hints at it nor offers it.
    if key == .command {
      cap.commands = shown.offersCommands ? KeyRowWords.showCommands : nil
      cap.hint = shown.offersCommands ? cap.hint : nil
    }
    if key == .keyboard, typing {
      cap.face = .symbol(KeyRowSymbols.hideKeyboard)
      cap.name = KeyRowWords.hideKeyboard
    }
    if key == .more {
      cap.value = shown.swapped ? KeyRowWords.shortcutsShown : KeyRowWords.shortcutsHidden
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
    case .escape: (.symbol(KeyRowSymbols.escape), KeyRowWords.escape)
    case .tab: (.symbol(KeyRowSymbols.tab), KeyRowWords.tab)
    case .space: (.symbol(KeyRowSymbols.space), KeyRowWords.space)
    case .returnKey: (.symbol(KeyRowSymbols.returnKey), KeyRowWords.returnKey)
    case .delete: (.symbol(KeyRowSymbols.delete), KeyRowWords.delete)
    case .control: (.symbol(KeyRowSymbols.control), KeyRowWords.control)
    case .option: (.symbol(KeyRowSymbols.option), KeyRowWords.option)
    case .command: (.symbol(KeyRowSymbols.command), KeyRowWords.command)
    case .shift: (.symbol(KeyRowSymbols.shift), KeyRowWords.shift)
    case .left: (.symbol(KeyRowSymbols.left), KeyRowWords.left)
    case .right: (.symbol(KeyRowSymbols.right), KeyRowWords.right)
    case .up: (.symbol(KeyRowSymbols.up), KeyRowWords.up)
    case .down: (.symbol(KeyRowSymbols.down), KeyRowWords.down)
    case .arrows: (.arrows, KeyRowWords.arrows)
    case .paste: (.symbol(KeyRowSymbols.paste), KeyRowWords.paste)
    case .more: (.more, KeyRowWords.more)
    case .keyboard: (.symbol(KeyRowSymbols.keyboard), KeyRowWords.showKeyboard)
    case .function(let number): (.word(KeyRowWords.function(number)), KeyRowWords.function(number))
    case .forwardDelete: (.symbol(KeyRowSymbols.forwardDelete), KeyRowWords.forwardDelete)
    case .home: (.symbol(KeyRowSymbols.home), KeyRowWords.home)
    case .end: (.symbol(KeyRowSymbols.end), KeyRowWords.end)
    case .pageUp: (.pageArrow(up: true), KeyRowWords.pageUp)
    case .pageDown: (.pageArrow(up: false), KeyRowWords.pageDown)
    case .switchApps: (.symbol(KeyRowSymbols.switchApps), KeyRowWords.switchApps)
    case .spotlight: (.symbol(KeyRowSymbols.spotlight), KeyRowWords.spotlight)
    case .missionControl: (.symbol(KeyRowSymbols.missionControl), KeyRowWords.missionControl)
    case .appWindows: (.symbol(KeyRowSymbols.appWindows), KeyRowWords.appWindows)
    case .showDesktop: (.symbol(KeyRowSymbols.showDesktop), KeyRowWords.showDesktop)
    case .apps: (.symbol(KeyRowSymbols.apps), KeyRowWords.apps)
    case .notificationCenter: (.symbol(KeyRowSymbols.notificationCenter), KeyRowWords.notificationCenter)
    case .desktopLeft: (.symbol(KeyRowSymbols.desktopLeft), KeyRowWords.desktopLeft)
    case .desktopRight: (.symbol(KeyRowSymbols.desktopRight), KeyRowWords.desktopRight)
    case .lookUp: (.symbol(KeyRowSymbols.lookUp), KeyRowWords.lookUp)
    case .customize: (.symbol(KeyRowSymbols.customize), KeyRowWords.customize)
    case .allKeys: (.symbol(KeyRowSymbols.allKeys), KeyRowWords.allKeys)
    case .macCommand(let command): (.symbol(KeyRowSymbols.command(command)), MacMenuWords.command(command))
    case .character: (.word(RowShortcutRules.face(key)), RowShortcutRules.face(key))
    case .shortcut: (.word(""), "")
    }
  }

  // What VoiceOver reads after a modifier's name.
  private static func value(_ latch: Latch) -> String {
    switch latch {
    case .off: KeyRowWords.off
    case .once: KeyRowWords.once
    case .locked: KeyRowWords.locked
    case .held: KeyRowWords.held
    }
  }
}
