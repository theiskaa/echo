/// The keys row as it shows over the bottom of the Mac's picture while the person controls it: the keys it can hold, of
/// which it lays out as many as its width holds (``KeyRowFit``), the keys More's tray holds after those that didn't
/// fit, whether the tray is open, and whether its keys send.
public struct KeyRowState: Equatable, Sendable {
  /// The keys the row can hold, each as it shows: Esc, Tab, the modifiers, the arrows as four keys and as one pad,
  /// Paste and More.
  public var caps: [KeyRowCap]
  /// The keys More's tray always holds, in their order, after the row's that didn't fit.
  public var more: [KeyRowCap]
  /// Whether More's tray is open above the row.
  public var trayOpen: Bool
  /// Whether its keys play haptics: where the device plays them and the person keeps them on.
  public var haptics: Bool
  /// The tip over it the first time its Paste is used; nil once it has gone.
  public var tip: KeyRowTip?
  /// Whether the keys send: not while input doesn't go to the Mac, when they show dimmed and take no touch.
  public var isEnabled: Bool

  /// Creates the row.
  public init(
    caps: [KeyRowCap],
    more: [KeyRowCap],
    trayOpen: Bool = false,
    haptics: Bool = false,
    tip: KeyRowTip? = nil,
    isEnabled: Bool = true
  ) {
    self.caps = caps
    self.more = more
    self.trayOpen = trayOpen
    self.haptics = haptics
    self.tip = tip
    self.isEnabled = isEnabled
  }

  /// The keys the row can hold.
  public var present: Set<KeyRowKey> {
    Set(caps.map(\.key))
  }

  /// Whether More wears its dot: while its tray is closed, a modifier in it is held once, locked or held.
  ///
  /// - Parameter tray: The keys in the tray at the row's width.
  /// - Returns: Whether it does.
  public func marksMore(tray: [KeyRowKey]) -> Bool {
    let latched = caps(tray)
      .contains { ($0.latch ?? .off) != .off }
    return !trayOpen && latched
  }

  /// The caps of `keys`, in their order, leaving out any it doesn't have.
  ///
  /// - Parameter keys: The keys.
  /// - Returns: Their caps.
  public func caps(_ keys: [KeyRowKey]) -> [KeyRowCap] {
    let all = caps + more
    return keys.compactMap { key in all.first { $0.key == key } }
  }
}
