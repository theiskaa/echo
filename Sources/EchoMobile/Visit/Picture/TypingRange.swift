#if os(iOS)
  import UIKit

  /// A run of the on-screen keyboard's text (``TypingBuffer``), in UTF-16 units from its start.
  final class TypingRange: UITextRange {
    /// The run.
    let range: Range<Int>

    /// Creates the run.
    ///
    /// - Parameter range: The run.
    init(_ range: Range<Int>) {
      self.range = range
    }

    override var start: UITextPosition {
      TypingPosition(range.lowerBound)
    }

    override var end: UITextPosition {
      TypingPosition(range.upperBound)
    }

    override var isEmpty: Bool {
      range.isEmpty
    }
  }
#endif
