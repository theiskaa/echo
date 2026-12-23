/// The words in the drawing of Echo's menu on a Mac, open with sharing on, which the introduction shows on iOS.
public struct DrawnMenuState: Equatable, Sendable {
  /// "Share this Mac", beside its switch.
  public var share: String
  /// "Pair iPhone or iPad…".
  public var pair: String
  /// "Settings…".
  public var settings: String

  /// Creates the words.
  public init(share: String, pair: String, settings: String) {
    self.share = share
    self.pair = pair
    self.settings = settings
  }
}
