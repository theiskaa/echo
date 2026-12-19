/// Keyboard in Settings on iOS: the control shortcut; the way to Customize Keys, when the keys row shows and whether
/// its keys play haptics; Zoom to Type and Line Typing; the hardware keyboard's switches and Trackpad Swipes; and
/// Customize Keys' page itself, with the form for a shortcut of the person's own while one is open.
public struct MobileKeyboardSettingsState: Equatable, Sendable {
  /// "Keys", over the keys row's choices.
  public var keys: String
  /// "Customize Keys", the row that opens its page.
  public var customize: String
  /// Customize Keys' page.
  public var editor: KeyRowEditorState
  /// The form for a shortcut of the person's own, while one is open.
  public var shortcutForm: ShortcutEditorState?
  /// Show Keys: "Automatically" or "Always".
  public var showKeys: MenuRowState
  /// The switch for the keys' haptics; nil where the device plays none.
  public var haptics: SwitchRowState?
  /// Under the keys row's choices.
  public var keysFootnote: String
  /// The switch for whether the picture zooms in on where the person types as Echo's keyboard comes up.
  public var zoomToType: SwitchRowState
  /// The switch for whether Live and Line show over Echo's keyboard, so the person can write a line before it goes.
  public var lineTyping: SwitchRowState
  /// "Hardware Keyboard", over the switches.
  public var hardwareKeyboard: String
  /// The control shortcut, as the Mac's Settings draws it.
  public var shortcut: ShortcutCardState
  /// The switch that sends ⌥Tab and ⌥Space as ⌘Tab and ⌘Space.
  public var remaps: SwitchRowState
  /// The switch that sends ⌘. as Esc.
  public var periodEscapes: SwitchRowState
  /// Trackpad Swipes: the key that, held, makes a trackpad's two-finger swipe the Mac's, or Off.
  public var swipeKey: MenuRowState
  /// Under the switches.
  public var hardwareFootnote: String

  /// Creates the page.
  public init(
    keys: String,
    customize: String,
    editor: KeyRowEditorState,
    shortcutForm: ShortcutEditorState?,
    showKeys: MenuRowState,
    haptics: SwitchRowState?,
    keysFootnote: String,
    zoomToType: SwitchRowState,
    lineTyping: SwitchRowState,
    hardwareKeyboard: String,
    shortcut: ShortcutCardState,
    remaps: SwitchRowState,
    periodEscapes: SwitchRowState,
    swipeKey: MenuRowState,
    hardwareFootnote: String
  ) {
    self.keys = keys
    self.customize = customize
    self.editor = editor
    self.shortcutForm = shortcutForm
    self.showKeys = showKeys
    self.haptics = haptics
    self.keysFootnote = keysFootnote
    self.zoomToType = zoomToType
    self.lineTyping = lineTyping
    self.hardwareKeyboard = hardwareKeyboard
    self.shortcut = shortcut
    self.remaps = remaps
    self.periodEscapes = periodEscapes
    self.swipeKey = swipeKey
    self.hardwareFootnote = hardwareFootnote
  }
}
