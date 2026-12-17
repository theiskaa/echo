/// The keys row as it shows over the bottom of the Mac's picture while the person controls it: the person's keys in a
/// left card and a middle, the shortcut keys More swaps into the middle in their place, the right side's keys, which
/// the row lays out at its width (``KeyRowFit``), and whether its keys send.
public struct KeyRowState: Equatable, Sendable {
  /// Every key it can show, each as it shows, looked up by its key.
  public var caps: [KeyRowCap]
  /// The left card's keys, which stay at the row's leading end.
  public var left: [KeyRowKey]
  /// The middle's keys, in the person's order, which scroll where they don't fit.
  public var middle: [KeyRowKey]
  /// The right side's keys, in order, which stay in view: More, which stands at the keys' card's end, the tools' card's
  /// keys, the arrows' joystick unless hidden and the on-screen keyboard's key (``KeyRowSide``).
  public var right: [KeyRowKey]
  /// The shortcut keys: the person's favorites, in their order, then All Keys.
  public var shortcuts: [KeyRowKey]
  /// Whether the shortcut keys stand in the middle in place of the person's keys, as More turned them on.
  public var swapped: Bool
  /// The list of every key and command while it is open from All Keys; nil while it is closed.
  public var allKeys: AllKeysState?
  /// The tip over it, about pasting or about the middle's keys; nil while none shows.
  public var tip: KeyRowTip?
  /// Whether the keys send: not while input doesn't go to the Mac, when they show dimmed and take no touch.
  public var isEnabled: Bool
  /// What each key but Actions says to VoiceOver while the row stands dimmed as the person watches, under the trackpad:
  /// Actions stays live, the tip takes its button, and a tap on another key sends ``KeyRowEvent/watchingPress(_:)``;
  /// nil otherwise.
  public var watching: String?
  /// The key first in view where the middle rests; nil for its start.
  public var middleStart: KeyRowKey?
  /// Whether the middle slides once toward its keys waiting and back as it first scrolls.
  public var nudges: Bool
  /// The panel of the Mac's commands over the pad, while ⌘ held opened it; nil while it is closed.
  public var panel: CommandPanelState?

  /// Creates the row.
  public init(
    caps: [KeyRowCap],
    left: [KeyRowKey],
    middle: [KeyRowKey],
    right: [KeyRowKey],
    shortcuts: [KeyRowKey] = [],
    swapped: Bool = false,
    allKeys: AllKeysState? = nil,
    tip: KeyRowTip? = nil,
    isEnabled: Bool = true,
    watching: String? = nil,
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false,
    panel: CommandPanelState? = nil
  ) {
    self.caps = caps
    self.left = left
    self.middle = middle
    self.right = right
    self.shortcuts = shortcuts
    self.swapped = swapped
    self.allKeys = allKeys
    self.tip = tip
    self.isEnabled = isEnabled
    self.watching = watching
    self.middleStart = middleStart
    self.nudges = nudges
    self.panel = panel
  }

  /// Whether the row as a whole is dimmed and takes no touch: while input doesn't go to the Mac, but not as the person
  /// watches, when each key but Actions is dimmed on its own (``waits(_:)``) and the tip stays live.
  var dimmed: Bool {
    !isEnabled && watching == nil
  }

  /// Whether a key waits for control as the person watches: dimmed, sending nothing, a tap on it telling how its keys
  /// go. Actions never waits, as it sends nothing to the Mac.
  ///
  /// - Parameter key: The key.
  /// - Returns: Whether it waits.
  func waits(_ key: KeyRowKey) -> Bool {
    watching != nil && key != .palette
  }

  /// Each modifier's latch, by its key.
  var latches: [KeyRowKey: Latch] {
    caps.reduce(into: [:]) { latches, cap in
      if let latch = cap.latch {
        latches[cap.key] = latch
      }
    }
  }

  /// Whether More wears its dot: while the shortcut keys stand in the middle, a modifier of the person's keys out of
  /// sight there is held once, locked or held, so a latch never goes on unseen.
  var marksMore: Bool {
    let latched = caps(middle)
      .contains { ($0.latch ?? .off) != .off }
    return swapped && latched
  }

  /// The cap of `key`: the first it has for it; nil where it has none.
  ///
  /// - Parameter key: The key.
  /// - Returns: Its cap.
  public func cap(for key: KeyRowKey) -> KeyRowCap? {
    caps.first { $0.key == key }
  }

  /// The caps of `keys`, in their order, leaving out any it doesn't have.
  ///
  /// - Returns: Their caps.
  public func caps(_ keys: [KeyRowKey]) -> [KeyRowCap] {
    keys.compactMap(cap(for:))
  }
}
