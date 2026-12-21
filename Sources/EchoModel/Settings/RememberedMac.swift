/// A Mac in Settings' lists: one that may open this one, one this Mac opens, or another found.
public struct RememberedMac: Equatable, Sendable, Identifiable {
  /// A switch on a Mac allowed to open this one: Sound, which lets it hear this Mac, or Unlock, which lets it unlock
  /// this Mac from its lock screen.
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
    /// The Mac's row, which the switch's change names.
    public var row: String

    /// Creates the switch.
    public init(title: String, shown: String, symbol: String, label: String, isOn: Bool, row: String) {
      self.title = title
      self.shown = shown
      self.symbol = symbol
      self.label = label
      self.isOn = isOn
      self.row = row
    }
  }

  /// Its identity in lists.
  public var id: String
  /// Its name.
  public var name: String
  /// "Can control" or "Can watch".
  public var detail: String
  /// Its symbol.
  public var symbol: String
  /// What VoiceOver calls the menu that holds Forget: "More for Studio".
  public var menuLabel: String
  /// What Forget asks first: "Forget Studio?".
  public var forgetQuestion: String
  /// Under Forget's question: what forgetting it does.
  public var forgetDetail: String
  /// What Forget sends, or nil for a Mac that can't be forgotten.
  public var forgetEvent: SettingsEvent?
  /// Whether it may hear this Mac, for a Mac allowed to open it; nil for none.
  public var sound: Switch?
  /// Whether it may unlock this Mac from its lock screen, for a Mac allowed to open and control it; nil for none.
  public var unlock: Switch?

  /// Creates the row.
  public init(
    id: String,
    name: String,
    detail: String,
    symbol: String,
    menuLabel: String = "",
    forgetQuestion: String = "",
    forgetDetail: String = "",
    forgetEvent: SettingsEvent? = nil,
    sound: Switch? = nil,
    unlock: Switch? = nil
  ) {
    self.id = id
    self.name = name
    self.detail = detail
    self.symbol = symbol
    self.menuLabel = menuLabel
    self.forgetQuestion = forgetQuestion
    self.forgetDetail = forgetDetail
    self.forgetEvent = forgetEvent
    self.sound = sound
    self.unlock = unlock
  }
}
