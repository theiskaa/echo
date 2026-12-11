#if os(iOS)
  import UIKit

  /// A place in the on-screen keyboard's text (``TypingBuffer``), in UTF-16 units from its start.
  final class TypingPosition: UITextPosition {
    /// How far from the text's start.
    let offset: Int

    /// Creates the place.
    ///
    /// - Parameter offset: How far from the text's start.
    init(_ offset: Int) {
      self.offset = offset
    }
  }
#endif
