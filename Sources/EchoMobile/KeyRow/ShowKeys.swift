/// When the keys row shows while the person controls the Mac, as Settings' Show Keys says. Its raw values are what the
/// device keeps, the first two as the switch it once was, off and on.
nonisolated enum ShowKeys: Int, Sendable {
  /// While it helps: after a touch, with the on-screen keyboard up, or with no hardware keyboard attached.
  case automatically
  /// Whatever the person last used.
  case always
  /// Not at all, above the on-screen keyboard too.
  case never

  /// Whether the row shows by this choice, wherever it can show at all.
  ///
  /// - Parameter helping: Whether the row helps now (``KeyRowShown/helps(keyboardUp:last:hardwareKeyboard:)``).
  /// - Returns: Whether it shows.
  func shows(helping: Bool) -> Bool {
    self == .always || self == .automatically && helping
  }

  /// What Show Keys or Hide Keys in the menu makes it. Show Keys, while the row is away, asks for it with Always. Hide
  /// Keys goes back to Automatically, or to Never where Automatically would still show the row.
  ///
  /// - Parameter helping: Whether the row helps now (``KeyRowShown/helps(keyboardUp:last:hardwareKeyboard:)``).
  /// - Returns: The new choice.
  func toggled(helping: Bool) -> ShowKeys {
    guard shows(helping: helping) else {
      return .always
    }
    return helping ? .never : .automatically
  }
}
