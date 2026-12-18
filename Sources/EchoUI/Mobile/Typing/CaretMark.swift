import SwiftUI

/// Marks the one character the caret stands beside, which ``CaretRenderer`` draws the caret at: after it, or, at the
/// text's start, before it.
struct CaretMark: TextAttribute {
  /// Whether the caret stands after the character rather than before it.
  var after: Bool
}
