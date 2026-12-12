/// What stands under the picture while the person watches a Mac that lets this device control it: that they watch, that
/// their touches stay here, and Take Control, where the thumb already is.
public struct WatchingCardState: Equatable, Sendable {
  /// "Watching Studio".
  public var title: String
  /// "Your touches stay here until you take control."
  public var detail: String
  /// "Take Control".
  public var take: String
  /// The control shortcut, beside Take Control once the person last used a hardware keyboard or pointer; nil otherwise.
  public var keys: String?

  /// Creates the state.
  public init(title: String, detail: String, take: String, keys: String? = nil) {
    self.title = title
    self.detail = detail
    self.take = take
    self.keys = keys
  }
}
