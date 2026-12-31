import EchoModel

/// The keys row's keys as the Mac's key codes, and the codes of the keys that repeat while a finger holds them. Pure.
package enum KeyRowCodes {
  /// The codes of the row's keys that repeat while held (``KeyRowKey/repeating``).
  package static let repeating = Set(KeyRowKey.repeating.compactMap(code))

  /// A key's code on the Mac; nil for a key that sends none itself.
  ///
  /// - Parameter key: The key.
  /// - Returns: Its code.
  package static func code(_ key: KeyRowKey) -> UInt16? {
    switch key {
    case .escape: KeyCode.escape
    case .tab: KeyCode.tab
    case .space: KeyCode.space
    case .returnKey: KeyCode.returnKey
    case .delete: KeyCode.delete
    case .control: KeyCode.leftControl
    case .option: KeyCode.leftOption
    case .command: KeyCode.leftCommand
    case .shift: KeyCode.leftShift
    case .left: KeyCode.left
    case .right: KeyCode.right
    case .up: KeyCode.up
    case .down: KeyCode.down
    case .function(let number): function(number)
    case .forwardDelete: KeyCode.forwardDelete
    case .home: KeyCode.home
    case .end: KeyCode.end
    case .pageUp: KeyCode.pageUp
    case .pageDown: KeyCode.pageDown
    case .arrows, .paste, .more, .keyboard, .talk, .switchApps, .windows, .lastWindow, .spotlight, .missionControl,
      .appWindows, .showDesktop, .apps, .notificationCenter, .desktopLeft, .desktopRight, .lookUp, .shortcut,
      .character, .macCommand, .allKeys, .customize, .palette:
      nil
    }
  }

  // F1 to F19's codes, by number.
  private static func function(_ number: Int) -> UInt16? {
    let row = KeyCode.functionRow + KeyCode.laterFunctionRow
    return row.indices.contains(number - 1) ? row[number - 1] : nil
  }
}
