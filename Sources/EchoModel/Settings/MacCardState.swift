/// A paired Mac's card in the Mac's Settings: what it may do on this Mac, whether this Mac opens it, and a menu that
/// ends either.
public struct MacCardState: Equatable, Sendable, Identifiable {
  /// A switch on the card of a Mac allowed to open this one: Sound, which lets it hear this Mac, or Unlock, which lets
  /// it unlock this Mac from its lock screen.
  public struct Switch: Equatable, Sendable {
    /// "Sound" or "Unlock".
    public var title: String
    /// Its title and how it stands: "Sound on".
    public var shown: String
    /// Its symbol.
    public var symbol: String
    /// What VoiceOver calls it: "Let Studio hear this Mac".
    public var label: String
    /// Whether it may.
    public var isOn: Bool

    /// Creates the switch.
    public init(title: String, shown: String, symbol: String, label: String, isOn: Bool) {
      self.title = title
      self.shown = shown
      self.symbol = symbol
      self.label = label
      self.isOn = isOn
    }
  }

  /// Its row, which a change of its switches names.
  public var id: String
  /// Its name.
  public var name: String
  /// Its symbol.
  public var symbol: String
  /// What it may do on this Mac: "Can control this Mac".
  public var detail: String
  /// Whether this Mac opens it, and where: "This Mac opens it too, at studio.local"; nil for an iPhone or iPad, which
  /// is never opened.
  public var opened: String?
  /// What VoiceOver calls its menu: "More for Studio".
  public var menuLabel: String
  /// What its menu ends, each after asking: this Mac letting it in, and this Mac opening it.
  public var forgets: [MacForgetState]
  /// Whether it may hear this Mac, for a Mac allowed to open it; nil for none.
  public var sound: Switch?
  /// Whether it may unlock this Mac from its lock screen, for a Mac allowed to open and control it; nil for none.
  public var unlock: Switch?

  /// Creates the card.
  public init(
    id: String,
    name: String,
    symbol: String,
    detail: String,
    opened: String? = nil,
    menuLabel: String,
    forgets: [MacForgetState],
    sound: Switch? = nil,
    unlock: Switch? = nil
  ) {
    self.id = id
    self.name = name
    self.symbol = symbol
    self.detail = detail
    self.opened = opened
    self.menuLabel = menuLabel
    self.forgets = forgets
    self.sound = sound
    self.unlock = unlock
  }
}
