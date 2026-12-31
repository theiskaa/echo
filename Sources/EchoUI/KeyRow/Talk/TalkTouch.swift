import SwiftUI

/// Where the words the person says stand on the pad (``TalkTranscript``), for the device to ask which of them a tap is
/// on: they take no touch there, as a finger moves the Mac's pointer and pinches the picture over them too. Points are
/// the window's.
@MainActor
public final class TalkTouch {
  /// The words; nil while none stand there.
  var words: LettersPlace?

  /// Creates it, with no words.
  public init() {}

  /// The letter of the words at a point.
  ///
  /// - Parameter point: The point, in the window.
  /// - Returns: The letter, counted from the words' start; nil where none stands.
  public func letter(at point: CGPoint) -> Int? {
    words?.letter(at: point)
  }
}
