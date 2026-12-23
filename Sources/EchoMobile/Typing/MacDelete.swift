/// What Delete on the Mac takes of text: the character before the caret, but in the scripts that write marks about a
/// letter, as Thai, Hindi and Arabic do, one letter or mark at a time. Pure.
nonisolated enum MacDelete {
  // Those scripts, from Armenian to Limbu in Unicode's order, as a text view of macOS 27.0 was seen to delete them.
  private static let apart: Range<UInt32> = 0x530..<0x1950

  /// How many Deletes take all of `text`.
  static func count(_ text: some Sequence<Character>) -> Int {
    text.reduce(0) { $0 + count($1) }
  }

  /// What is left of `text` once `deletes` Deletes went, each at its end.
  static func left(of text: String, after deletes: Int) -> String {
    var left = text
    for _ in 0..<deletes {
      guard let last = left.last else {
        break
      }
      if count(last) > 1 {
        left.unicodeScalars.removeLast()
      } else {
        left.removeLast()
      }
    }
    return left
  }

  private static func count(_ character: Character) -> Int {
    max(1, character.unicodeScalars.count { apart.contains($0.value) })
  }
}
