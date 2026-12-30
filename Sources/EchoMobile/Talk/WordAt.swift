import Foundation

/// Which word stands where the person tapped a text: by the system's own word breaks, so Japanese and Thai, which put
/// no space between words, have words too. Pure.
nonisolated enum WordAt {
  /// The word at a letter: the one it is in, or, on a space or a mark, the one before it, or else the text's first.
  ///
  /// - Parameters:
  ///   - letter: The letter, counted from the text's start.
  ///   - text: The text.
  /// - Returns: The word, in units of the text; nil where it has none.
  static func word(at letter: Int, in text: String) -> Range<Int>? {
    let place = text.index(text.startIndex, offsetBy: letter, limitedBy: text.endIndex) ?? text.endIndex
    var word: Range<String.Index>?
    text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, range, _, stop in
      if word == nil || range.lowerBound <= place {
        word = range
      } else {
        stop = true
      }
    }
    return word.map { word in
      let units = text.utf16
      let start = units.distance(from: units.startIndex, to: word.lowerBound)
      return start..<(start + units.distance(from: word.lowerBound, to: word.upperBound))
    }
  }
}
