/// The keys row as it shows over the bottom of the Mac's picture while the person controls it: every key it can show,
/// of which it lays out as many as its width holds (``KeyRowFit``), the page of More's that shows, and whether its keys
/// send.
public struct KeyRowState: Equatable, Sendable {
  /// Every key the row can show, each as it shows: Esc, Tab, the modifiers, the arrows as four keys and as one pad,
  /// Paste and More, then More's own keys.
  public var caps: [KeyRowCap]
  /// Which page shows: 0 for the first, then More's in turn.
  public var page: Int
  /// Whether the keys send: not while the picture is paused, when they show dimmed and take no touch.
  public var isEnabled: Bool

  /// Creates the row.
  public init(caps: [KeyRowCap], page: Int = 0, isEnabled: Bool = true) {
    self.caps = caps
    self.page = page
    self.isEnabled = isEnabled
  }

  /// The keys it has, whatever page shows them.
  public var present: Set<KeyRowKey> {
    Set(caps.map(\.key))
  }

  /// The caps of `keys`, in their order, leaving out any it doesn't have.
  ///
  /// - Parameter keys: The keys.
  /// - Returns: Their caps.
  public func caps(_ keys: [KeyRowKey]) -> [KeyRowCap] {
    keys.compactMap { key in caps.first { $0.key == key } }
  }
}
