/// The visited Mac's own items where no menu bar holds them, in a menu named for it: Switch Apps, Spotlight and Quit
/// App, which send ⌘Tab, ⌘Space and ⌘Q there.
public struct MacItemsState: Equatable, Sendable {
  /// The Mac's name, the menu's title.
  public var name: String
  /// "Switch Apps on Studio".
  public var switchApps: String
  /// "Spotlight on Studio".
  public var spotlight: String
  /// "Quit App on Studio".
  public var quitApp: String
  /// Whether they apply: only while the person controls the Mac.
  public var sends: Bool

  /// Creates the state.
  public init(name: String, switchApps: String, spotlight: String, quitApp: String, sends: Bool) {
    self.name = name
    self.switchApps = switchApps
    self.spotlight = spotlight
    self.quitApp = quitApp
    self.sends = sends
  }
}
