import CoreGraphics

/// A row of the command palette: an action, or something on the Mac visited, by its name and its symbol or icon, with
/// what tells it from another of its name and its keys where it has them, greyed under its reason while it can't run
/// now, and the letters of its name that matched what was typed.
public struct PaletteRow: Equatable, Sendable, Identifiable {
  /// What it does.
  public var action: PaletteAction
  /// Its name: "Send Files…".
  public var title: String
  /// What tells it from another of its name: a window's app, or the menus a command is in; nil for none.
  public var detail: String?
  /// Its symbol's system name.
  public var symbol: String
  /// The icon it shows in its symbol's place: that of the app the Mac named, or of a window's; nil for none, or until
  /// it comes.
  public var icon: CGImage?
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

  /// What VoiceOver reads after its name: what tells it from another of its name, then its keys.
  public var value: String {
    [detail, keys].compactMap(\.self)
      .joined(separator: ", ")
  }

  /// Creates a row.
  public init(
    action: PaletteAction,
    title: String,
    detail: String? = nil,
    symbol: String,
    icon: CGImage? = nil,
    keys: String? = nil,
    reason: String? = nil,
    matched: Range<Int>? = nil
  ) {
    self.action = action
    self.title = title
    self.detail = detail
    self.symbol = symbol
    self.icon = icon
    self.keys = keys
    self.reason = reason
    self.matched = matched
  }
}
