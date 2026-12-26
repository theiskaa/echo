/// A paired Mac, iPhone or iPad in the Mac's Settings: whether it asks before it opens this Mac, what it may do here as
/// chips, and a menu that turns Sound and Unlock on or off, says whether this Mac opens it, and ends either way the two
/// are paired.
public struct PairedMacState: Equatable, Sendable, Identifiable {
  /// One thing a device may do on this Mac, drawn on or off: Watch or Control, Sound, Unlock. It only shows; the menu
  /// changes it.
  public struct Chip: Equatable, Sendable {
    /// Its symbol.
    public var symbol: String
    /// "Control".
    public var title: String
    /// Whether the device may.
    public var isOn: Bool

    /// Creates the chip.
    public init(symbol: String, title: String, isOn: Bool) {
      self.symbol = symbol
      self.title = title
      self.isOn = isOn
    }
  }

  /// A tick in the menu of a device allowed to open this Mac: Sound, which lets it hear this Mac, or Unlock, which lets
  /// it unlock this Mac from its lock screen.
  public struct Tick: Equatable, Sendable {
    /// "Sound" or "Unlock".
    public var title: String
    /// Whether it may.
    public var isOn: Bool

    /// Creates the tick.
    public init(title: String, isOn: Bool) {
      self.title = title
      self.isOn = isOn
    }
  }

  /// Its card, which a change of its ticks names.
  public var id: String
  /// Its name.
  public var name: String
  /// Its symbol.
  public var symbol: String
  /// Whether it asks first: "Opens this Mac without asking", or "Has to ask before opening this Mac".
  public var detail: String
  /// What it may do on this Mac, each drawn on or off.
  public var chips: [Chip]
  /// The chips in one line, which VoiceOver reads for them: "Can control, with sound"; nil for a device that has to
  /// ask, whose line says all there is.
  public var may: String?
  /// Whether this Mac opens it, and where, in its menu: "This Mac opens it too, at studio.local"; nil for an
  /// iPhone or iPad, which is never opened.
  public var opened: String?
  /// What VoiceOver calls its menu: "More for Studio".
  public var menuLabel: String
  /// What its menu ends, each after asking: this Mac letting it in, and this Mac opening it.
  public var forgets: [MacForgetState]
  /// Whether it may hear this Mac, for a device allowed to open it; nil for none.
  public var sound: Tick?
  /// Whether it may unlock this Mac from its lock screen, for a device allowed to open and control it; nil for none.
  public var unlock: Tick?

  /// Creates the device.
  public init(
    id: String,
    name: String,
    symbol: String,
    detail: String,
    chips: [Chip],
    may: String?,
    opened: String? = nil,
    menuLabel: String,
    forgets: [MacForgetState],
    sound: Tick? = nil,
    unlock: Tick? = nil
  ) {
    self.id = id
    self.name = name
    self.symbol = symbol
    self.detail = detail
    self.chips = chips
    self.may = may
    self.opened = opened
    self.menuLabel = menuLabel
    self.forgets = forgets
    self.sound = sound
    self.unlock = unlock
  }
}
