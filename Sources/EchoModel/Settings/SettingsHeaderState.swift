/// The title band over a page of the Mac's Settings: Back and Forward through the pages seen, and the page's name.
public struct SettingsHeaderState: Equatable, Sendable {
  /// The page's name: "Devices", or this Mac's own.
  public var title: String
  /// "Back".
  public var back: String
  /// "Forward".
  public var forward: String
  /// Whether a page was seen before this one.
  public var canGoBack: Bool
  /// Whether Back left a page to go forward to.
  public var canGoForward: Bool

  /// Creates the band.
  public init(title: String, back: String, forward: String, canGoBack: Bool, canGoForward: Bool) {
    self.title = title
    self.back = back
    self.forward = forward
    self.canGoBack = canGoBack
    self.canGoForward = canGoForward
  }
}
