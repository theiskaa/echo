/// A Mac in Settings' lists: one that may open this one, one this Mac opens, or another found.
public struct RememberedMac: Equatable, Sendable, Identifiable {
  /// The switch that lets a Mac allowed to open this one hear it too.
  public struct Sound: Equatable, Sendable {
    /// "Sound".
    public var title: String
    /// What VoiceOver calls it: "Let Studio hear this Mac".
    public var label: String
    /// Whether it may.
    public var isOn: Bool
    /// The Mac's row, which the switch's change names.
    public var row: String

    /// Creates the switch.
    public init(title: String, label: String, isOn: Bool, row: String) {
      self.title = title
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
  /// What Forget asks first: "Forget Studio?".
  public var forgetQuestion: String
  /// Under Forget's question: what forgetting it does.
  public var forgetDetail: String
  /// What Forget sends, or nil for a Mac that can't be forgotten.
  public var forgetEvent: SettingsEvent?
  /// Whether it may hear this Mac, for a Mac allowed to open it; nil for none.
  public var sound: Sound?

  /// Creates the row.
  public init(
    id: String,
    name: String,
    detail: String,
    symbol: String,
    forgetQuestion: String = "",
    forgetDetail: String = "",
    forgetEvent: SettingsEvent? = nil,
    sound: Sound? = nil
  ) {
    self.id = id
    self.name = name
    self.detail = detail
    self.symbol = symbol
    self.forgetQuestion = forgetQuestion
    self.forgetDetail = forgetDetail
    self.forgetEvent = forgetEvent
    self.sound = sound
  }
}
