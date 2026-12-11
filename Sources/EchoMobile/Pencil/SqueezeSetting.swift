/// What the person set a squeeze of the Pencil to do, in the iPad's Settings, as Echo reads it.
nonisolated enum SqueezeSetting: Equatable {
  /// A tool's palette or action, which on the Mac's picture is its context menu: a secondary click.
  case secondaryClick
  /// A shortcut of the system's, which the system runs itself.
  case runShortcut
  /// Nothing.
  case ignore
}
