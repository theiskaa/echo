/// Something on the Mac visited that the command palette opens by name: one of its windows, its apps or the menu
/// commands of the app in front there, by the answer that named it and its number.
public struct MacThing: Hashable, Sendable {
  /// What it is.
  public enum Kind: Hashable, Sendable {
    /// A window on its screen, and the display it is on.
    case window(display: UInt32)
    /// An app, open or not.
    case app
    /// A menu command of the app in front.
    case command
  }

  /// What it is.
  public var kind: Kind
  /// The ask whose answer named it.
  public var ask: UInt32
  /// Its number: a window's id, or an app's or a command's place in the answer.
  public var number: UInt32

  /// Creates it.
  public init(kind: Kind, ask: UInt32, number: UInt32) {
    self.kind = kind
    self.ask = ask
    self.number = number
  }
}
