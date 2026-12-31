import SwiftUI

extension Text.Layout {
  /// The top of the line the caret or what is selected begins on (``CaretMark``, ``SelectedMark``), from the text's
  /// own; nil with neither.
  var caretTop: CGFloat? {
    first { line in
      line.contains { $0[CaretMark.self] != nil || $0[SelectedMark.self] != nil }
    }?
    .typographicBounds.rect.minY
  }
}
