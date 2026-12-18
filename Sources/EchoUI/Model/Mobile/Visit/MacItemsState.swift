/// The visited Mac's own items, in a menu named for it: Switch Apps and Spotlight, which send ⌘Tab and ⌘Space there,
/// and the Mac's commands this device keeps or may keep, each sent with its own keys alone.
public struct MacItemsState: Equatable, Sendable {
  /// One of the Mac's commands, as the menu names it.
  public struct Command: Equatable, Sendable {
    /// The command.
    public var command: MacCommand
    /// Its name: "Hide App".
    public var title: String

    /// Creates the item.
    public init(command: MacCommand, title: String) {
      self.command = command
      self.title = title
    }
  }

  /// The Mac's name, the menu's title.
  public var name: String
  /// The symbol of the Mac's icon, as chosen or guessed from its name, beside the menu's title.
  public var symbol: String
  /// "Switch Apps".
  public var switchApps: String
  /// "Spotlight".
  public var spotlight: String
  /// The Mac's commands, in order, none with a key of its own.
  public var commands: [Command]
  /// Whether they apply: only while the person controls the Mac on a live picture.
  public var sends: Bool
  /// Whether Switch Apps applies: as the others do, but not while its Tab is held down on the Mac from here.
  public var switchAppsSends: Bool
  /// Whether Spotlight applies: as the others do, but not while its Space is held down on the Mac from here.
  public var spotlightSends: Bool
  /// Why they don't apply, over them while they don't: "Take control to use these"; nil while they do.
  public var reason: String?

  /// Creates the state, Switch Apps and Spotlight applying as the others do unless said.
  public init(
    name: String,
    symbol: String,
    switchApps: String,
    spotlight: String,
    commands: [Command],
    sends: Bool,
    switchAppsSends: Bool? = nil,
    spotlightSends: Bool? = nil,
    reason: String?
  ) {
    self.name = name
    self.symbol = symbol
    self.switchApps = switchApps
    self.spotlight = spotlight
    self.commands = commands
    self.sends = sends
    self.switchAppsSends = switchAppsSends ?? sends
    self.spotlightSends = spotlightSends ?? sends
    self.reason = reason
  }
}
