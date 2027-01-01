/// A paired Mac, iPhone or iPad in the Mac's Settings: whether it asks before it opens this Mac, what it may do here as
/// switches, and a menu that says whether this Mac opens it and ends either way the two are paired.
public struct PairedMacState: Equatable, Sendable, Identifiable {
  /// One thing a device may do on this Mac, which a press lets it do or not: Control, Sound or Unlock.
  public struct Chip: Equatable, Sendable {
    /// Its symbol.
    public var symbol: String
    /// "Control".
    public var title: String
    /// Whether the device may.
    public var isOn: Bool
    /// What a press does.
    public var event: SettingsEvent

    /// Creates the chip.
    public init(symbol: String, title: String, isOn: Bool, event: SettingsEvent) {
      self.symbol = symbol
      self.title = title
      self.isOn = isOn
      self.event = event
    }
  }

  /// Its card.
  public var id: String
  /// Its name.
  public var name: String
  /// Its symbol.
  public var symbol: String
  /// Whether it asks first: "Opens this Mac without asking", or "Has to ask before opening this Mac".
  public var detail: String
  /// What it may do on this Mac, Unlock only for one that may control it; none for a device that has to ask.
  public var chips: [Chip]
  /// "You choose what it may do when it asks.", in the switches' place for a device that has to ask; nil for one with
  /// switches.
  public var note: String?
  /// Whether this Mac opens it, and where, in its menu: "This Mac opens it too, at studio.local"; nil for an
  /// iPhone or iPad, which is never opened.
  public var opened: String?
  /// What VoiceOver calls its menu: "More for Studio".
  public var menuLabel: String
  /// What its menu ends, each after asking: this Mac letting it in, and this Mac opening it.
  public var forgets: [MacForgetState]

  /// Creates the device.
  public init(
    id: String,
    name: String,
    symbol: String,
    detail: String,
    chips: [Chip],
    note: String? = nil,
    opened: String? = nil,
    menuLabel: String,
    forgets: [MacForgetState]
  ) {
    self.id = id
    self.name = name
    self.symbol = symbol
    self.detail = detail
    self.chips = chips
    self.note = note
    self.opened = opened
    self.menuLabel = menuLabel
    self.forgets = forgets
  }
}
