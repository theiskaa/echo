/// The keys row as it shows over the bottom of the Mac's picture while the person controls it: the person's keys in a
/// left card, a middle and More's tray, the right card's keys, which the row lays out at its width (``KeyRowFit``),
/// whether the tray is open, and whether its keys send.
public struct KeyRowState: Equatable, Sendable {
  /// Every key it can show, each as it shows, looked up by its key.
  public var caps: [KeyRowCap]
  /// The left card's keys, which stay at the row's leading end.
  public var left: [KeyRowKey]
  /// The middle's keys, in the person's order, which scroll where they don't fit.
  public var middle: [KeyRowKey]
  /// The right card's keys, which stay at the row's trailing end: More while its tray holds a key, the arrows as
  /// their pad unless hidden, and the on-screen keyboard's key where typing with it is built.
  public var right: [KeyRowKey]
  /// More's keys, in the person's order, then Customize.
  public var tray: [KeyRowKey]
  /// Whether More's tray is open above the row.
  public var trayOpen: Bool
  /// Whether its keys play haptics: where the device plays them and the person keeps them on.
  public var haptics: Bool
  /// The tip over it, about pasting or about the middle's keys; nil while none shows.
  public var tip: KeyRowTip?
  /// Whether the keys send: not while input doesn't go to the Mac, when they show dimmed and take no touch.
  public var isEnabled: Bool
  /// The key first in view where the middle rests; nil for its start.
  public var middleStart: KeyRowKey?
  /// Whether the middle slides once toward its keys waiting and back as it first scrolls.
  public var nudges: Bool

  /// Creates the row.
  public init(
    caps: [KeyRowCap],
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey],
    tray: [KeyRowKey],
    trayOpen: Bool = false,
    haptics: Bool = false,
    tip: KeyRowTip? = nil,
    isEnabled: Bool = true,
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false
  ) {
    self.caps = caps
    self.left = left
    self.middle = middle
    self.right = right
    self.tray = tray
    self.trayOpen = trayOpen
    self.haptics = haptics
    self.tip = tip
    self.isEnabled = isEnabled
    self.middleStart = middleStart
    self.nudges = nudges
  }

  /// Each modifier's latch, by its key.
  var latches: [KeyRowKey: Latch] {
    caps.reduce(into: [:]) { latches, cap in
      if let latch = cap.latch {
        latches[cap.key] = latch
      }
    }
  }

  /// Whether More wears its dot: while its tray is closed, a modifier in it is held once, locked or held.
  var marksMore: Bool {
    let latched = caps(tray)
      .contains { ($0.latch ?? .off) != .off }
    return !trayOpen && latched
  }

  /// The caps of `keys`, in their order, leaving out any it doesn't have.
  ///
  /// - Returns: Their caps.
  public func caps(_ keys: [KeyRowKey]) -> [KeyRowCap] {
    keys.compactMap { key in caps.first { $0.key == key } }
  }
}
