/// The iPad's Settings: this iPad's name; the keyboard's part, with the control shortcut; and the Macs it opens, each
/// with Forget, which asks first.
public struct MobileSettingsState: Equatable, Sendable {
  /// "Settings".
  public var title: String
  /// "Done", which closes it.
  public var done: String
  /// "This iPad", over its name.
  public var thisIPad: String
  /// The field for this iPad's name.
  public var name: NameFieldState
  /// The control shortcut, as the Mac's Settings draws it.
  public var shortcut: ShortcutCardState
  /// The keyboard's part: the keys row, key repeat, and the hardware keyboard's switches.
  public var keyboard: MobileKeyboardSettingsState
  /// The Macs this iPad opens.
  public var macs: MacListState
  /// "Forget", on a row and in the question it asks first.
  public var forget: String

  /// Creates Settings.
  public init(
    title: String,
    done: String,
    thisIPad: String,
    name: NameFieldState,
    shortcut: ShortcutCardState,
    keyboard: MobileKeyboardSettingsState,
    macs: MacListState,
    forget: String
  ) {
    self.title = title
    self.done = done
    self.thisIPad = thisIPad
    self.name = name
    self.shortcut = shortcut
    self.keyboard = keyboard
    self.macs = macs
    self.forget = forget
  }
}
