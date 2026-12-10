/// The keys row as it shows over the bottom of the Mac's picture while the person controls it: the keys its first page
/// can hold, of which it lays out as many as its width holds (``KeyRowFit``), the keys More holds after those that
/// didn't fit, the page of More's that shows, and whether its keys send.
public struct KeyRowState: Equatable, Sendable {
  /// The keys the first page can hold, each as it shows: Esc, Tab, the modifiers, the arrows as four keys and as one
  /// pad, Paste and More.
  public var caps: [KeyRowCap]
  /// The keys More always holds, in their order, after the first page's that didn't fit.
  public var more: [KeyRowCap]
  /// Which page shows: 0 for the first, then More's in turn.
  public var page: Int
  /// Whether the keys send: not while input doesn't go to the Mac, when they show dimmed and take no touch.
  public var isEnabled: Bool

  /// Creates the row.
  public init(caps: [KeyRowCap], more: [KeyRowCap], page: Int = 0, isEnabled: Bool = true) {
    self.caps = caps
    self.more = more
    self.page = page
    self.isEnabled = isEnabled
  }

  /// The keys the first page can hold.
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
