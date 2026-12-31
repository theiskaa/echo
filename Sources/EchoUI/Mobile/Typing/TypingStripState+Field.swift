import SwiftUI

extension TypingStripState {
  /// What the field writes: ``waiting``, then what an input method composes, underlined as the system marks it, then
  /// ``after``.
  var composed: AttributedString {
    var composing = AttributedString(composing)
    composing.underlineStyle = .single
    return AttributedString(waiting) + composing + AttributedString(after)
  }

  /// What VoiceOver reads for the field: what waits, a word being chosen with it, or the line's placeholder while
  /// nothing does.
  var spoken: String {
    hasText ? String(composed.characters) : placeholder
  }

  /// The character of `count` the caret is drawn against: the one before it, or at the start the first, before which
  /// it stands. A caret past the end stands after the last.
  ///
  /// - Parameter count: How many characters the field shows: what waits, or the placeholder.
  /// - Returns: The character's place and whether the caret stands after it; nil with no caret, with something selected
  ///   in its place, or with nothing shown.
  func caretMark(in count: Int) -> (index: Int, after: Bool)? {
    guard let caret, selected == nil, count > .zero else {
      return nil
    }
    let after = caret > .zero
    return (after ? min(caret, count) - 1 : .zero, after)
  }
}
