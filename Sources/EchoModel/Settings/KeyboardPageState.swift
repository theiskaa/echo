/// Keyboard: the control shortcut on a panel of its own, and the keys that go across while controlling.
public struct KeyboardPageState: Equatable, Sendable {
  /// The control shortcut.
  public var shortcut: ShortcutCardState
  /// "While you control", over the rows.
  public var title: String
  /// The switch that sends system shortcuts to the other Mac.
  public var systemShortcuts: SwitchRowState
  /// Whether system shortcuts can go, as Accessibility here allows.
  public var footnote: String
  /// Zoom to Type, in a group of its own, where the front end has it.
  public var zoomToType: SwitchRowState?

  /// Creates the page.
  public init(
    shortcut: ShortcutCardState,
    title: String,
    systemShortcuts: SwitchRowState,
    footnote: String,
    zoomToType: SwitchRowState? = nil
  ) {
    self.shortcut = shortcut
    self.title = title
    self.systemShortcuts = systemShortcuts
    self.footnote = footnote
    self.zoomToType = zoomToType
  }
}
