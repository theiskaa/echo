/// The visited Mac's own items, in a menu named for it: Switch Apps, Spotlight and Quit App, which send ⌘Tab, ⌘Space
/// and ⌘Q there.
public struct MacItemsState: Equatable, Sendable {
  /// The Mac's name, the menu's title.
  public var name: String
  /// The symbol of the Mac's icon, as chosen or guessed from its name, beside the menu's title.
  public var symbol: String
  /// "Switch Apps on Studio".
  public var switchApps: String
  /// "Spotlight on Studio".
  public var spotlight: String
  /// "Quit App on Studio", which has no key of its own.
  public var quitApp: String
  /// Whether they apply: only while the person controls the Mac.
  public var sends: Bool

  /// Creates the state.
  public init(name: String, symbol: String, switchApps: String, spotlight: String, quitApp: String, sends: Bool) {
    self.name = name
    self.symbol = symbol
    self.switchApps = switchApps
    self.spotlight = spotlight
    self.quitApp = quitApp
    self.sends = sends
  }
}
