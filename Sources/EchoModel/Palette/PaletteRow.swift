/// A row of the command palette: an action by its name and symbol, with its keys where it has them, greyed under its
/// reason while it can't run now, and the letters of its name that matched what was typed.
public struct PaletteRow: Equatable, Sendable, Identifiable {
  /// What it does.
  public var action: PaletteAction
  /// Its name: "Send Files…".
  public var title: String
  /// Its symbol's system name.
  public var symbol: String
  /// The keys that do it here too, as a menu writes them: "⌘1"; nil for none.
  public var keys: String?
  /// Why it can't run now: "Take control to send files"; nil while it can.
  public var reason: String?
  /// The letters of its name that matched what was typed, by their places in it, drawn bold; nil for none.
  public var matched: Range<Int>?

  /// The row's identity: its action.
  public var id: PaletteAction {
    action
  }

  /// Whether it runs now.
  public var runs: Bool {
    reason == nil
  }

  /// Creates a row.
  public init(
    action: PaletteAction,
    title: String,
    symbol: String,
    keys: String? = nil,
    reason: String? = nil,
    matched: Range<Int>? = nil
  ) {
    self.action = action
    self.title = title
    self.symbol = symbol
    self.keys = keys
    self.reason = reason
    self.matched = matched
  }
}
