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
  /// The right side's keys, in order, which stay in view: at full screen's sides the person's own with the tools; More,
  /// which stands at the keys' card's end, the tools' card's keys, the arrows' joystick unless hidden and the on-screen
  /// keyboard's key (``KeyRowSide``).
  public var right: [KeyRowKey]
  /// The shortcut keys: the person's favorites, in their order, then All Keys.
  public var shortcuts: [KeyRowKey]
  /// Whether the shortcut keys stand in the middle in place of the person's keys, as More turned them on.
  public var swapped: Bool
  /// The list of every key and command while it is open from All Keys; nil while it is closed.
  public var allKeys: AllKeysState?
  /// The tip about the keys, about pasting or about the middle's keys; nil while none shows. The pad says it where it
  /// holds the visit's notes, else it stands over the row (``rowTip``).
  public var tip: KeyRowTip?
  /// Whether the keys send: not while input doesn't go to the Mac, when they show dimmed and take no touch.
  public var isEnabled: Bool
  /// The key first in view where the middle rests; nil for its start.
  public var middleStart: KeyRowKey?
  /// Whether the middle slides once toward its keys waiting and back as it first scrolls.
  public var nudges: Bool
  /// The panel of the Mac's commands over the pad, while ⌘ held opened it; nil while it is closed.
  public var panel: CommandPanelState?
  /// The card of the Mac's windows, while it is open; nil while it is closed.
  public var windows: WindowCardState?
  /// What the person says, while they talk to type; nil while they don't. The row's keys give their place to its three.
  public var talk: TalkState?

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
    middleStart: KeyRowKey? = nil,
    nudges: Bool = false,
    panel: CommandPanelState? = nil,
    windows: WindowCardState? = nil,
    talk: TalkState? = nil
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
    self.middleStart = middleStart
    self.nudges = nudges
    self.panel = panel
    self.windows = windows
    self.talk = talk
  }

  /// Its keys card by card, which is all a layout needs of it.
  public var cards: KeyRowCards {
    KeyRowCards(left: left, middle: middle, right: right, shortcuts: shortcuts)
  }

  /// Each modifier's latch, by its key.
  package var latches: [KeyRowKey: Latch] {
    caps.reduce(into: [:]) { latches, cap in
      if let latch = cap.latch {
        latches[cap.key] = latch
      }
    }
  }

  /// The tip as it stands over the row: none while ``panel`` or ``windows`` is open or the person talks, as those open
  /// in its place.
  package var rowTip: KeyRowTip? {
    panel == nil && windows == nil && talk == nil ? tip : nil
  }

  /// Whether a panel, card, list or tip of the keys is open, or the person talks.
  public var isOpen: Bool {
    let opened = panel != nil || windows != nil || allKeys != nil
    return opened || tip != nil || talk != nil
  }

  /// Whether nothing of the keys is under way: nothing of theirs is open and no modifier is held or locked, so they
  /// may go out of the way.
  public var isAtRest: Bool {
    !isOpen && caps.allSatisfy { ($0.latch ?? .off) == .off }
  }

  /// Whether More wears its dot: while the shortcut keys stand in the middle, a modifier of the person's keys out of
  /// sight there is held once, locked or held, so a latch never goes on unseen.
  package var marksMore: Bool {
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

  /// Whether a key stands on the left card or on the page the middle shows, so it is there to press.
  ///
  /// - Parameter key: The key.
  /// - Returns: Whether it does.
  public func shows(_ key: KeyRowKey) -> Bool {
    let page = swapped ? shortcuts : middle
    return left.contains(key) || page.contains(key)
  }
}
