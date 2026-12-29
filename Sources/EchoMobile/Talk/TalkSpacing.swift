import Foundation

/// The space between what was typed last and what is said next, which no speech holds. Pure.
nonisolated enum TalkSpacing {
  // The marks that end a word or close a phrase, after which the next word stands apart.
  private static let closing = CharacterSet(charactersIn: ".,!?:;…%)]}”’»")
  private static let ending = CharacterSet.alphanumerics.union(closing)

  // The scripts written with no space between words: Thai, Lao, Tibetan and Burmese; Khmer; Japanese's kana and the
  // characters Chinese and Japanese share; and the full-width forms.
  private static let unspaced: [ClosedRange<UInt32>] = [
    0x0E00...0x109F, 0x1780...0x17FF, 0x2E80...0x9FFF, 0xF900...0xFAFF, 0xFF00...0xFFEF, 0x20000...0x3FFFF,
  ]

  /// What was said, with a space before it where it follows a word.
  ///
  /// - Parameters:
  ///   - words: What was said.
  ///   - before: What is known to stand before the Mac's caret; empty for nothing known.
  /// - Returns: The text to type.
  static func spaced(_ words: String, after before: String) -> String {
    guard let last = before.unicodeScalars.last, let first = words.unicodeScalars.first else {
      return words
    }
    let follows = ending.contains(last)
    let begins = CharacterSet.alphanumerics.contains(first)
    let scripts = [last, first]
    let apart = !scripts.contains { scalar in unspaced.contains { $0.contains(scalar.value) } }
    return follows && begins && apart ? " " + words : words
  }
}
