/// Keyboard in Settings on iOS: the keys row first, the way to Customize Keys, when the row shows and whether its keys
/// play haptics; typing, Zoom to Type and Line Typing; and what an attached keyboard does, the control shortcut, which
/// has a page of its own, its switches and Trackpad Swipes; with Customize Keys' page itself, and the form for a
/// shortcut of the person's own while one is open.
public struct MobileKeyboardSettingsState: Equatable, Sendable {
  /// "Keys", over the keys row's choices.
  public var keys: String
  /// "Customize Keys", the row that opens its page.
  public var customize: String
  /// Customize Keys' page.
  public var editor: KeyRowEditorState
  /// The form for a shortcut of the person's own, while one is open.
  public var shortcutForm: ShortcutEditorState?
  /// Show Keys: "Always", "When I touch" or "Never".
  public var showKeys: MenuRowState
  /// The switch for the keys' haptics; nil where the device plays none.
  public var haptics: SwitchRowState?
  /// Under the keys row's choices; nil where there is nothing to say.
  public var keysFootnote: String?
  /// "Typing", over its switches.
  public var typing: String
  /// The switch for whether the picture zooms in on where the person types as Echo's keyboard comes up.
  public var zoomToType: SwitchRowState
  /// The switch for whether Live and Line show over Echo's keyboard, so the person can write a line before it goes.
  public var lineTyping: SwitchRowState
  /// "With a keyboard attached", over what an attached keyboard does.
  public var hardwareKeyboard: String
  /// The control shortcut's card, on its own page, as the Mac's Settings draws it.
  public var shortcut: ShortcutCardState
  /// The control shortcut as its row shows it, the key apart from its modifiers: "⌘ /".
  public var shortcutShown: String
  /// "Control Shortcut", the title of the card's page.
  public var shortcutPage: String
  /// The switch that sends ⌥Tab and ⌥Space as ⌘Tab and ⌘Space.
  public var remaps: SwitchRowState
  /// The switch that sends ⌘. as Esc.
  public var periodEscapes: SwitchRowState
  /// Trackpad Swipes: the key that, held, makes a trackpad's two-finger swipe the Mac's, or Off.
  public var swipeKey: MenuRowState
  /// Under an attached keyboard's rows: what the key chosen for Trackpad Swipes does; nil with none chosen.
  public var hardwareFootnote: String?

  /// Creates the page.
  public init(
    keys: String,
    customize: String,
    editor: KeyRowEditorState,
    shortcutForm: ShortcutEditorState?,
    showKeys: MenuRowState,
    haptics: SwitchRowState?,
    keysFootnote: String?,
    typing: String,
    zoomToType: SwitchRowState,
    lineTyping: SwitchRowState,
    hardwareKeyboard: String,
    shortcut: ShortcutCardState,
    shortcutShown: String,
    shortcutPage: String,
    remaps: SwitchRowState,
    periodEscapes: SwitchRowState,
    swipeKey: MenuRowState,
    hardwareFootnote: String?
  ) {
    self.keys = keys
    self.customize = customize
    self.editor = editor
    self.shortcutForm = shortcutForm
    self.showKeys = showKeys
    self.haptics = haptics
    self.keysFootnote = keysFootnote
    self.typing = typing
    self.zoomToType = zoomToType
    self.lineTyping = lineTyping
    self.hardwareKeyboard = hardwareKeyboard
    self.shortcut = shortcut
    self.shortcutShown = shortcutShown
    self.shortcutPage = shortcutPage
    self.remaps = remaps
    self.periodEscapes = periodEscapes
    self.swipeKey = swipeKey
    self.hardwareFootnote = hardwareFootnote
  }
}
