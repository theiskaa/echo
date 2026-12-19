import CoreGraphics

// What the typing field's words measured as they laid out: the size their layout took, and where the words stood in it.
final class TypingWordsFrame: Equatable {
  static let space = "words"
  var size: CGSize = .zero
  var words: CGRect = .zero

  static func == (lhs: TypingWordsFrame, rhs: TypingWordsFrame) -> Bool {
    lhs.size == rhs.size && lhs.words == rhs.words
  }
}
