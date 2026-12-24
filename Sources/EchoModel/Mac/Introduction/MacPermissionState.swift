/// A permission on the introduction's page for them, which are turned on in order: the page's main button does what the
/// one to do now needs. A row still off is a button that asks for its own, whatever its turn.
public struct MacPermissionState: Equatable, Sendable, Identifiable {
  /// Where it stands, with the word its row ends in, if any.
  public enum Standing: Equatable, Sendable {
    /// On already: "Allowed".
    case on(String)
    /// The one to do now: the first still off, or refused until Echo reopens, or the one last asked for.
    case present
    /// The one to do now, asked for: a spinner, as Echo waits for macOS.
    case asked
    /// Off, and its turn hasn't come: "Next".
    case next(String)
    /// Off, and before the one to do now, which the person asked for first.
    case passed
  }

  /// Its identity in lists.
  public var id: String
  /// Its symbol.
  public var symbol: String
  /// Its name in System Settings.
  public var title: String
  /// What it is for, or once asked what Echo waits for.
  public var detail: String
  /// Where it stands.
  public var standing: Standing
  /// What a click on the row does, with the words VoiceOver calls it by, as "Allow Accessibility…"; nil once it is on,
  /// and while Echo reopens.
  public var ask: RowAction?

  /// Creates the row.
  public init(id: String, symbol: String, title: String, detail: String, standing: Standing, ask: RowAction? = nil) {
    self.id = id
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.standing = standing
    self.ask = ask
  }
}
