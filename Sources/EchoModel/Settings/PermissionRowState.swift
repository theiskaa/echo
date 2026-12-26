/// A permission as Settings shows it: what it is for, and where it stands.
public struct PermissionRowState: Equatable, Sendable, Identifiable {
  /// Where it stands, with the words of its control.
  public enum Status: Equatable, Sendable {
    /// Allowed: "On", a button that opens its list in System Settings, where alone it is changed, with the words that
    /// say so.
    case on(String, change: String)
    /// Off: "Allow…".
    case allow(String)
    /// Asked, and maybe turned on already, which this run can't see: "Reopen", and "Allow…"; or on, and given only once
    /// Echo reopens: "Reopen" alone.
    case reopen(String, allow: String?)
    /// Echo is reopening: no button, so it can't be asked twice.
    case reopening(String)
  }

  /// Its identity in lists.
  public var id: String
  /// Its symbol, on its card's tile, and on the introduction's row.
  public var symbol: String
  /// That tile's colour.
  public var tint: RowTint
  /// Its title.
  public var title: String
  /// What it is for, or where it stands.
  public var detail: String
  /// A rarer fix, quieter, under the detail; nil for none.
  public var hint: String?
  /// Whether the detail says it is off, drawn in the label's colour rather than as a quiet line.
  public var isWarning: Bool
  /// Where it stands.
  public var status: Status

  /// Creates the row.
  public init(
    id: String,
    symbol: String,
    tint: RowTint,
    title: String,
    detail: String,
    hint: String? = nil,
    isWarning: Bool = false,
    status: Status
  ) {
    self.id = id
    self.symbol = symbol
    self.tint = tint
    self.title = title
    self.detail = detail
    self.hint = hint
    self.isWarning = isWarning
    self.status = status
  }

  /// Whether it is allowed.
  public var isOn: Bool {
    if case .on = status {
      return true
    }
    return false
  }
}
