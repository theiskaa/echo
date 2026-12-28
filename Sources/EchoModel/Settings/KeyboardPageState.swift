/// Keyboard: whether a Mac opens controlled, the control shortcut, and what the keys do while controlling.
public struct KeyboardPageState: Equatable, Sendable {
  /// Start in Control, over the control shortcut.
  public var startInControl: SwitchRowState
  /// "Shortcut", over the control shortcut.
  public var shortcutTitle: String
  /// The control shortcut.
  public var shortcut: ShortcutCardState
  /// "While You Control", over the two cards.
  public var title: String
  /// The switch that sends system shortcuts to the other Mac.
  public var systemShortcuts: SwitchRowState
  /// The shortcuts that go, as keys over that switch: ⌘ Space, ⌘ Tab, and ⌃ ↑ for Mission Control.
  public var systemShortcutKeys: [[String]]
  /// What they wait for while on, with Accessibility here off; nil while they go.
  public var systemShortcutsProblem: WarningRowState?
  /// Zoom to Type.
  public var zoomToType: SwitchRowState
  /// A word as if typed, drawn large over that switch: "Hello".
  public var zoomSample: String

  /// Creates the page.
  public init(
    startInControl: SwitchRowState,
    shortcutTitle: String,
    shortcut: ShortcutCardState,
    title: String,
    systemShortcuts: SwitchRowState,
    systemShortcutKeys: [[String]],
    systemShortcutsProblem: WarningRowState?,
    zoomToType: SwitchRowState,
    zoomSample: String
  ) {
    self.startInControl = startInControl
    self.shortcutTitle = shortcutTitle
    self.shortcut = shortcut
    self.title = title
    self.systemShortcuts = systemShortcuts
    self.systemShortcutKeys = systemShortcutKeys
    self.systemShortcutsProblem = systemShortcutsProblem
    self.zoomToType = zoomToType
    self.zoomSample = zoomSample
  }
}
