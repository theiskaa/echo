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
  /// The arrow the row sends now, from the pad or its own key; nil while none goes.
  public var lit: KeyRowKey?
  /// How many arrows the row has sent, each repeat counted, so each lights and ticks as it goes.
  public var beats: Int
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
    lit: KeyRowKey? = nil,
    beats: Int = 0,
    haptics: Bool = false,
    tip: KeyRowTip? = nil,
    isEnabled: Bool = true
  ) {
    self.caps = caps
    self.more = more
    self.trayOpen = trayOpen
    self.lit = lit
    self.beats = beats
    self.haptics = haptics
    self.tip = tip
    self.isEnabled = isEnabled
  }

  /// The keys the row can hold.
  public var present: Set<KeyRowKey> {
    Set(caps.map(\.key))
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
