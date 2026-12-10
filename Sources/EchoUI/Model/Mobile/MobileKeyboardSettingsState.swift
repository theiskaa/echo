/// The keyboard's part of the iPad's Settings: when the keys row shows and whether its keys play haptics, how held keys
/// repeat, and, under the control shortcut, the hardware keyboard's switches.
public struct MobileKeyboardSettingsState: Equatable, Sendable {
  /// "Keys", over the keys row's choices.
  public var keys: String
  /// Show Keys: "Automatically" or "Always".
  public var showKeys: MenuRowState
  /// The switch for the keys' haptics; nil where the device plays none.
  public var haptics: SwitchRowState?
  /// Under the keys row's choices.
  public var keysFootnote: String
  /// "Key Repeat", over its sliders.
  public var keyRepeat: String
  /// How long a key is held before it repeats.
  public var repeatDelay: SliderRowState
  /// How fast a held key repeats.
  public var repeatRate: SliderRowState
  /// Under the sliders.
  public var repeatFootnote: String
  /// "Hardware Keyboard", over the control shortcut and the switches.
  public var hardwareKeyboard: String
  /// The switch that sends ⌥Tab and ⌥Space as ⌘Tab and ⌘Space.
  public var remaps: SwitchRowState
  /// The switch that sends ⌘. as Esc.
  public var periodEscapes: SwitchRowState
  /// Under the switches.
  public var hardwareFootnote: String

  /// Creates the keyboard's part.
  public init(
    keys: String,
    showKeys: MenuRowState,
    haptics: SwitchRowState?,
    keysFootnote: String,
    keyRepeat: String,
    repeatDelay: SliderRowState,
    repeatRate: SliderRowState,
    repeatFootnote: String,
    hardwareKeyboard: String,
    remaps: SwitchRowState,
    periodEscapes: SwitchRowState,
    hardwareFootnote: String
  ) {
    self.keys = keys
    self.showKeys = showKeys
    self.haptics = haptics
    self.keysFootnote = keysFootnote
    self.keyRepeat = keyRepeat
    self.repeatDelay = repeatDelay
    self.repeatRate = repeatRate
    self.repeatFootnote = repeatFootnote
    self.hardwareKeyboard = hardwareKeyboard
    self.remaps = remaps
    self.periodEscapes = periodEscapes
    self.hardwareFootnote = hardwareFootnote
  }
}
