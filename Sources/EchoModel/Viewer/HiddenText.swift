/// Text only what uses it may see: what a camera read off a Mac's code, which pairs with that Mac for a minute, or the
/// password typed for its lock screen. Nothing that describes, reflects or dumps this value shows the text, so it can't
/// reach a log by way of what carries it.
public struct HiddenText: Equatable, Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable
{
  /// The text.
  public let text: String

  /// Creates the value.
  ///
  /// - Parameter text: The text.
  public init(_ text: String) {
    self.text = text
  }

  /// That it is hidden text, and nothing of it.
  public var description: String {
    "hidden text"
  }

  /// That it is hidden text, and nothing of it.
  public var debugDescription: String {
    description
  }

  /// A mirror with nothing in it.
  public var customMirror: Mirror {
    Mirror(self, children: [:])
  }
}
