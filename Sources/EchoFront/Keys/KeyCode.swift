/// Key codes Echo itself acts on, as AppKit's events, the event tap and macOS's own shortcuts give them, and as the
/// iOS sends its keys: where a key is on the keyboard, whatever it types.
package enum KeyCode {
  /// Escape: alone, answers or puts away what is over the card, and stops recording a shortcut; with ⌘, the control
  /// shortcut Echo starts with.
  package static let escape: UInt16 = 53
  package static let tab: UInt16 = 48
  /// ↑ and ↓: in the main window, the row above or below; in the Mac's Settings, the section.
  package static let up: UInt16 = 126
  package static let down: UInt16 = 125
  package static let space: UInt16 = 49
  package static let returnKey: UInt16 = 36
  package static let enter: UInt16 = 76
  /// Delete, ⌫, which deletes back.
  package static let delete: UInt16 = 51
  /// The modifier keys, each by its side, as macOS numbers them.
  package static let leftShift: UInt16 = 56
  package static let rightShift: UInt16 = 60
  package static let leftControl: UInt16 = 59
  package static let rightControl: UInt16 = 62
  package static let leftOption: UInt16 = 58
  package static let rightOption: UInt16 = 61
  package static let leftCommand: UInt16 = 55
  package static let rightCommand: UInt16 = 54
  package static let capsLock: UInt16 = 57
  /// Fn, which only a Mac's own keyboard sends.
  package static let function: UInt16 = 63
  /// The key left of 1, ` on an ANSI keyboard.
  package static let grave: UInt16 = 50
  /// ., which iPadOS turns into Escape with ⌘.
  package static let period: UInt16 = 47
  package static let b: UInt16 = 11
  package static let c: UInt16 = 8
  package static let d: UInt16 = 2
  package static let f: UInt16 = 3
  package static let h: UInt16 = 4
  /// K, which opens the command palette with ⌘, or with ⌃⌘ while controlling.
  package static let k: UInt16 = 40
  /// N, which adds a Mac with ⌘.
  package static let n: UInt16 = 45
  /// O, which opens the Mac chosen with ⌘.
  package static let o: UInt16 = 31
  /// R, which looks for the Macs again with ⌘.
  package static let r: UInt16 = 15
  package static let q: UInt16 = 12
  /// V, which pastes with ⌘.
  package static let v: UInt16 = 9
  package static let slash: UInt16 = 44
  /// 3, 4 and 5 on the number row, macOS's screenshot keys.
  package static let screenshots: [UInt16] = [20, 21, 23]
  package static let arrows: Set<UInt16> = [123, 124, 125, 126]
  package static let f1: UInt16 = 122
  package static let f5: UInt16 = 96
  /// F1 to F8, then the rest to F20.
  package static let functionKeys: [UInt16] = [122, 120, 99, 118, 96, 97, 98, 100]
  package static let laterFunctionKeys: Set<UInt16> = [101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90]
  /// Help, Home, Page Up, Forward Delete, End and Page Down.
  package static let navigation: Set<UInt16> = [114, 115, 116, 117, 119, 121]
  /// F1 to F12, in order.
  package static let functionRow: [UInt16] = functionKeys + [101, 109, 103, 111]
  /// F13 to F19, in order, as `kVK_F13` to `kVK_F19` number them.
  package static let laterFunctionRow: [UInt16] = [105, 107, 113, 106, 64, 79, 80]
  /// ← and →, beside ↑ and ↓.
  package static let left: UInt16 = 123
  package static let right: UInt16 = 124
  /// Forward Delete, ⌦, then Home, End, Page Up and Page Down, the keys above the arrows on a full keyboard.
  package static let forwardDelete: UInt16 = 117
  package static let home: UInt16 = 115
  package static let end: UInt16 = 119
  package static let pageUp: UInt16 = 116
  package static let pageDown: UInt16 = 121
  /// The number pad's keys, which type what the number row and others type.
  package static let keypad: Set<UInt16> = [65, 67, 69, 71, 75, 76, 78, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92]

  /// Whether a key is a modifier key: one of a pair, Caps Lock or Fn. None of them repeats while held.
  ///
  /// - Parameter code: The key's code.
  /// - Returns: Whether it is.
  package static func isModifier(_ code: UInt16) -> Bool {
    modifierKeys.contains(code)
  }

  private static let modifierKeys: Set<UInt16> = [
    leftShift, rightShift, leftControl, rightControl, leftOption, rightOption, leftCommand, rightCommand, capsLock,
    function,
  ]

  /// Whether a key's events carry Fn whether or not Fn is held: the function keys, the arrows and the keys above them.
  ///
  /// - Parameter code: The key's code.
  /// - Returns: Whether it does.
  static func carriesFunction(_ code: UInt16) -> Bool {
    arrows.contains(code) || functionKeys.contains(code) || laterFunctionKeys.contains(code)
      || navigation.contains(code)
  }
}
