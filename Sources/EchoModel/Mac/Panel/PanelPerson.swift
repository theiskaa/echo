/// The Mac watching or controlling this one, first in the panel, with Stop; and while it hears this Mac, saying so with
/// Stop Sound.
public struct PanelPerson: Equatable, Sendable {
  /// Its name.
  public var name: String
  /// The SF Symbol for the kind of Mac.
  public var symbol: String
  /// "Controlling · since 10:31".
  public var detail: String
  /// "Controlling", said alone in the sidebar, which has no room for since when.
  public var doing: String
  /// "Stop".
  public var stop: String
  /// What this Mac can't give it, as the banner says: "Echo needs Screen Recording to share it."; nil for none.
  public var fix: String?
  /// "Hears this Mac's sound", while it does; nil otherwise.
  public var hearing: String?
  /// "Stop Sound".
  public var stopSound: String

  /// Creates the row.
  public init(
    name: String,
    symbol: String,
    detail: String,
    doing: String,
    stop: String,
    fix: String? = nil,
    hearing: String? = nil,
    stopSound: String = ""
  ) {
    self.name = name
    self.symbol = symbol
    self.detail = detail
    self.doing = doing
    self.stop = stop
    self.fix = fix
    self.hearing = hearing
    self.stopSound = stopSound
  }
}
