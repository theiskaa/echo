/// The row of the introduction's last page on the Mac that shows a code to an iPhone or iPad.
public struct MacPhoneState: Equatable, Sendable {
  /// "iPhone or iPad", over the row.
  public var heading: String
  /// Its symbol.
  public var symbol: String
  /// "Scan a code with Echo on it".
  public var title: String
  /// That one is paired, by the name of the one paired last, with a tick on the row; nil while none is.
  public var joined: String?
  /// "Show Code".
  public var show: String
  /// Whether it can be pressed now: not while sharing isn't running, nor while an update hands it over.
  public var isEnabled: Bool

  /// Creates the row.
  public init(
    heading: String,
    symbol: String,
    title: String,
    joined: String? = nil,
    show: String,
    isEnabled: Bool = true
  ) {
    self.heading = heading
    self.symbol = symbol
    self.title = title
    self.joined = joined
    self.show = show
    self.isEnabled = isEnabled
  }
}
