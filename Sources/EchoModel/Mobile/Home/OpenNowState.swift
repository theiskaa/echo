/// The Mac a visit is open to, first on the home on iOS: its name, where the visit stands in one line, Show, and
/// whether a small still of its picture stands in the picture's place.
public struct OpenNowState: Equatable, Sendable {
  /// "Open now", over the card.
  public var heading: String
  /// Its row's id, which its menu's events send.
  public var id: String
  /// Its name.
  public var name: String
  /// The symbol for its kind of Mac, which stands in the picture's place until there is a still of the picture.
  public var symbol: String
  /// "Watching", "Reconnecting", "Locked": the line's first half, which stands alone where the whole doesn't fit.
  public var status: String
  /// "Watching · this network", "Reconnecting", "Locked".
  public var line: String
  /// "Show".
  public var show: String
  /// Whether a still of the visit's picture shows in the picture's place: not before its first picture, nor while a
  /// message stands in the picture's place, when the Mac's symbol stands there alone.
  public var showsPicture: Bool
  /// Whether the picture's place is drawn faded, as while the visit reconnects.
  public var isDimmed: Bool
  /// What VoiceOver says of it: "Studio. Watching, on this network."
  public var spoken: String
  /// What VoiceOver says its tap does: "Shows Studio."
  public var hint: String

  /// Creates the card.
  public init(
    heading: String,
    id: String,
    name: String,
    symbol: String,
    status: String,
    line: String,
    show: String,
    showsPicture: Bool,
    isDimmed: Bool,
    spoken: String,
    hint: String
  ) {
    self.heading = heading
    self.id = id
    self.name = name
    self.symbol = symbol
    self.status = status
    self.line = line
    self.show = show
    self.showsPicture = showsPicture
    self.isDimmed = isDimmed
    self.spoken = spoken
    self.hint = hint
  }
}
