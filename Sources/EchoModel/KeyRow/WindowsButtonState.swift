/// The button that opens the card of the Mac's windows.
public struct WindowsButtonState: Equatable, Sendable {
  /// "Windows".
  public var title: String
  /// Whether the card is open.
  public var isOpen: Bool
  /// Whether it opens now: not while the person talks.
  public var isEnabled: Bool

  /// Creates it.
  public init(title: String, isOpen: Bool = false, isEnabled: Bool = true) {
    self.title = title
    self.isOpen = isOpen
    self.isEnabled = isEnabled
  }
}
