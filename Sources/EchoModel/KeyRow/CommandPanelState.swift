/// The panel of the Mac's commands over the pad while ⌘ is held: its title, the person's commands in their
/// groups, each with its words, keys and symbol, the one under the finger that opened it, and its Close button's words.
public struct CommandPanelState: Equatable, Sendable {
  /// One command on the panel.
  public struct Item: Equatable, Sendable, Identifiable {
    /// The command.
    public var command: MacCommand
    /// "Undo".
    public var name: String
    /// "⌘Z", as a Mac's menu writes it.
    public var keys: String
    /// What VoiceOver reads after its name: "Command Z".
    public var spoken: String
    /// Its symbol's name.
    public var symbol: String

    /// The item's identity: its command.
    public var id: MacCommand {
      command
    }

    /// Creates an item.
    public init(command: MacCommand, name: String, keys: String, spoken: String, symbol: String) {
      self.command = command
      self.name = name
      self.keys = keys
      self.spoken = spoken
      self.symbol = symbol
    }
  }

  /// "Commands".
  public var title: String
  /// Its commands, group by group: those that edit, then all the rest but the last.
  public var groups: [[Item]]
  /// The command on a line of its own at its foot, away from the rest: Quit App; nil where the person has it off.
  public var last: Item?
  /// The command under the finger that opened it, which its lift picks; nil while none is.
  public var under: MacCommand?
  /// "Close".
  public var close: String

  /// Creates the panel.
  public init(title: String, groups: [[Item]], last: Item? = nil, under: MacCommand? = nil, close: String) {
    self.title = title
    self.groups = groups
    self.last = last
    self.under = under
    self.close = close
  }
}
