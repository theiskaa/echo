/// What the keys row draws from beside the person's keys: each modifier's latch, whether the shortcut keys stand in the
/// middle, whether the list of every key or the card of the Mac's windows is open, and the panel of the Mac's commands
/// while it is open.
public struct KeyRowDisplay: Equatable, Sendable {
  /// Each modifier's latch, by its key.
  public var latches: [KeyRowKey: Latch]
  /// Whether the shortcut keys stand in the middle in place of the person's keys.
  public var swapped: Bool
  /// Whether the list of every key is open.
  public var allKeys: Bool
  /// The commands of the panel over the pad, while it is open; nil while it is closed.
  public var commands: [MacCommand]?
  /// The command under the finger on ⌘ that opened the panel.
  public var under: MacCommand?
  /// Whether ⌘ has a panel to open: not while the person turned every command off.
  public var offersCommands: Bool
  /// Whether the card of the Mac's windows is open.
  public var windows: Bool

  /// Creates what the row draws from: by default every modifier off, the person's keys in the middle, nothing open.
  ///
  /// - Parameters:
  ///   - latches: Each modifier's latch, by its key.
  ///   - swapped: Whether the shortcut keys stand in the middle.
  ///   - allKeys: Whether the list of every key is open.
  ///   - commands: The commands of the open panel; nil while it is closed.
  ///   - under: The command under the finger on ⌘.
  ///   - offersCommands: Whether ⌘ has a panel to open.
  ///   - windows: Whether the card of the Mac's windows is open.
  public init(
    latches: [KeyRowKey: Latch] = [:],
    swapped: Bool = false,
    allKeys: Bool = false,
    commands: [MacCommand]? = nil,
    under: MacCommand? = nil,
    offersCommands: Bool = true,
    windows: Bool = false
  ) {
    self.latches = latches
    self.swapped = swapped
    self.allKeys = allKeys
    self.commands = commands
    self.under = under
    self.offersCommands = offersCommands
    self.windows = windows
  }
}
