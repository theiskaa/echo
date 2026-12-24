import Foundation

/// A name inside a sentence with words in bold, whose ** the system reads as it localizes it. A name put in the
/// sentence itself would be read too, so a Mac called "*Studio*" would lose its stars and one called "echo.app" become
/// a link: the sentence is localized with ``namePlace`` where the name goes, and the name put there after.
extension AttributedString {
  /// Where a name goes in a sentence until it is put there: a character no sentence has.
  package static let namePlace = "\u{FFFC}"

  /// The sentence with a name in its one place, as it is written, in the bold its place is in.
  ///
  /// - Parameter name: The name.
  /// - Returns: The sentence.
  package func naming(_ name: String) -> AttributedString {
    var named = self
    // Once and never again: a name may have the place's own character in it.
    if let place = named.characters.firstIndex(where: { String($0) == Self.namePlace }) {
      named.characters.replaceSubrange(place..<named.characters.index(after: place), with: name)
    }
    return named
  }
}
