/// A permission on the introduction's page for them, which are turned on in order. It has no button of its own: the
/// page's main button does what the one to do now needs.
public struct MacPermissionState: Equatable, Sendable, Identifiable {
  /// Where it stands, with the word its row ends in, if any.
  public enum Standing: Equatable, Sendable {
    /// On already: "Allowed".
    case on(String)
    /// The one to do now.
    case present
    /// The one to do now, asked for: a spinner, as Echo waits for macOS.
    case asked
    /// Off, and its turn hasn't come: "Next".
    case next(String)
  }

  /// Its identity in lists, which the main button sends.
  public var id: String
  /// Its symbol.
  public var symbol: String
  /// Its name in System Settings.
  public var title: String
  /// What it is for, or once asked what Echo waits for.
  public var detail: String
  /// Where it stands.
  public var standing: Standing

  /// Creates the row.
  public init(id: String, symbol: String, title: String, detail: String, standing: Standing) {
    self.id = id
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.standing = standing
  }
}
