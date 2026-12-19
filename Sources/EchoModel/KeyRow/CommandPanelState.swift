/// The panel of the Mac's commands over the pad while ⌘ is held: its title, the person's commands in their order, each
/// with its words, keys and symbol, the one under the finger that opened it, and its Close button's words.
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
  /// Its commands, in the person's order.
  public var items: [Item]
  /// The command under the finger that opened it, which its lift picks; nil while none is.
  public var under: MacCommand?
  /// "Close".
  public var close: String

  /// Creates the panel.
  public init(title: String, items: [Item], under: MacCommand? = nil, close: String) {
    self.title = title
    self.items = items
    self.under = under
    self.close = close
  }
}
