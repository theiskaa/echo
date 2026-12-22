import EchoFront
import EchoUI

/// Keys the main window answers itself, before its content sees them.
enum MainKeys {
  /// What a key does: Esc, alone, answers Stay on the switch prompt, else puts away the sidebar shown over the card.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - hasModifiers: Whether ⌘, ⌃, ⌥ or ⇧ is held.
  ///   - prompting: Whether the switch prompt asks.
  ///   - overlayShown: Whether the sidebar shows over the card.
  /// - Returns: The event, or nil when the key goes on to the content.
  static func event(keyCode: UInt16, hasModifiers: Bool, prompting: Bool, overlayShown: Bool) -> MainEvent? {
    guard keyCode == KeyCode.escape, !hasModifiers else {
      return nil
    }
    if prompting {
      return .stay
    }
    return overlayShown ? .dismissSidebarOverlay : nil
  }

  /// What a key alone does while a page has the card and nothing is asked over it: ↑ and ↓ choose the row above or
  /// below in the list, staying at either end, and Return or Enter presses the page's button.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - state: What the window draws.
  /// - Returns: The event, or nil when the key goes on to the content.
  static func event(keyCode: UInt16, on state: MainState) -> MainWindowEvent? {
    switch state.stage {
    case .mac, .pair: state.prompt == nil ? page(keyCode, state) : nil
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

  private static func page(_ keyCode: UInt16, _ state: MainState) -> MainWindowEvent? {
    switch keyCode {
    case KeyCode.up: row(-1, in: state.sidebar)
    case KeyCode.down: row(1, in: state.sidebar)
    case KeyCode.returnKey, KeyCode.enter: state.stage.press.map(MainWindowEvent.main)
    default: nil
    }
  }

  private static func row(_ step: Int, in sidebar: SidebarState) -> MainWindowEvent? {
    let rows = sidebar.rows
    guard sidebar.isShown, !rows.isEmpty else {
      return nil
    }
    let chosen = rows.firstIndex { $0 == sidebar.selected }
    let next = chosen.map { min(max($0 + step, 0), rows.count - 1) } ?? 0
    return .step(to: rows[next])
  }
}
