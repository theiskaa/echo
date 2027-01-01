import EchoFront
import EchoUI
import EchoWire

/// Keys the main window answers itself, before its content sees them.
enum MainKeys {
  /// Whether a key is Esc to a Mac app: Esc alone, or ⌘., told by what it types, as layouts put the period on
  /// different keys, some with Shift.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - characters: What it types, read only with ⌘ held.
  ///   - held: The modifiers held.
  /// - Returns: Whether it is.
  static func isEscape(_ keyCode: UInt16, typing characters: @autoclosure () -> String?, _ held: Modifiers) -> Bool {
    switch held.intersection(.chord) {
    case []: keyCode == KeyCode.escape
    case .command, [.shift, .command]: characters() == "."
    default: false
    }
  }

  /// What Esc does: answers Stay on the switch prompt, else puts away the sidebar shown over the card, else presses
  /// Cancel. Held down, it never presses Cancel, so the press that put the sidebar away doesn't end the visit as well.
  ///
  /// - Parameters:
  ///   - prompting: Whether the switch prompt asks.
  ///   - overlayShown: Whether the sidebar shows over the card.
  ///   - connecting: Whether a Mac is being opened that hasn't let this one in.
  ///   - isRepeat: Whether the key is held and repeats.
  /// - Returns: The event, or nil when the key goes on to the content.
  static func escape(prompting: Bool, overlayShown: Bool, connecting: Bool, isRepeat: Bool) -> MainEvent? {
    if prompting {
      return .stay
    }
    if overlayShown {
      return .dismissSidebarOverlay
    }
    return connecting && !isRepeat ? .viewer(.leave) : nil
  }

  /// What a key alone does while nothing is asked over the card: ↑ and ↓ choose the row above or below in the list,
  /// staying at either end, on a page and where the card says how a visit ended, and Return or Enter presses the
  /// page's button.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - state: What the window draws.
  /// - Returns: The event, or nil when the key goes on to the content.
  static func event(keyCode: UInt16, on state: MainState) -> MainWindowEvent? {
    guard state.prompt == nil else {
      return nil
    }
    return switch state.stage {
    case .mac, .pair: step(keyCode, in: state.sidebar) ?? press(keyCode, on: state.stage)
    case .message where state.stage.hasEnded: step(keyCode, in: state.sidebar)
    case .reading, .connecting, .message, .picture: nil
    }
  }

  /// Whether a key does nothing in the window: Return or Enter held down, which presses once however long it is held.
  /// What comes up meanwhile, as a code to compare, is then never answered by the press that led to it. The Mac whose
  /// picture shows repeats a key held at its own pace, so it misses nothing.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - isRepeat: Whether the key is held and repeats.
  /// - Returns: Whether it is dropped.
  static func drops(keyCode: UInt16, isRepeat: Bool) -> Bool {
    isRepeat && (keyCode == KeyCode.returnKey || keyCode == KeyCode.enter)
  }

  private static func step(_ keyCode: UInt16, in sidebar: SidebarState) -> MainWindowEvent? {
    switch keyCode {
    case KeyCode.up: row(-1, in: sidebar)
    case KeyCode.down: row(1, in: sidebar)
    default: nil
    }
  }

  private static func press(_ keyCode: UInt16, on stage: StageState) -> MainWindowEvent? {
    switch keyCode {
    case KeyCode.returnKey, KeyCode.enter:
      if case .pair(let page) = stage, page.openSettings != nil {
        .openLocalNetwork
      } else {
        stage.press.map(MainWindowEvent.main)
      }
    default: nil
    }
  }

  private static func row(_ step: Int, in sidebar: SidebarState) -> MainWindowEvent? {
    guard sidebar.isShown else {
      return nil
    }
    let rows = sidebar.rows
    let chosen = rows.firstIndex { $0 == sidebar.selected }
    let next = chosen.map { min(max($0 + step, 0), rows.count - 1) } ?? 0
    return .step(to: rows[next])
  }
}
