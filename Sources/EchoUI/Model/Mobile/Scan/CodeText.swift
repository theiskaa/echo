/// The text a camera read off a code. A Mac's code holds what pairs with it for a minute, so nothing that describes,
/// reflects or dumps this value shows the text: it can't reach a log by way of what carries it.
public struct CodeText: Equatable, Sendable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
  /// The text read.
  public let text: String

  /// Creates the value.
  ///
  /// - Parameter text: The text read.
  public init(_ text: String) {
    self.text = text
  }

  /// That it is a code's text, and nothing of it.
  public var description: String {
    "a code's text"
  }

  /// That it is a code's text, and nothing of it.
  public var debugDescription: String {
    description
  }

  /// A mirror with nothing in it.
  public var customMirror: Mirror {
    Mirror(self, children: [:])
  }
}
