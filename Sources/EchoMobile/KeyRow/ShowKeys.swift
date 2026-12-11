/// When the keys row shows while the person controls the Mac, as Settings' Show Keys says. Its raw values are what the
/// device keeps, the first two as the switch it once was, off and on.
nonisolated enum ShowKeys: Int, Equatable, Sendable {
  /// While it helps: after a touch, with the on-screen keyboard up, or with no hardware keyboard attached.
  case automatically
  /// Whatever the person last used.
  case always
  /// Not at all, above the on-screen keyboard too.
  case never

  /// What Show Keys or Hide Keys in the menu makes it: Hide Keys, shown while it is Always, goes back to
  /// Automatically, and Show Keys asks for the row, from Never too.
  var toggled: ShowKeys {
    self == .always ? .automatically : .always
  }
}
