import SwiftUI

/// Draws text as it lays out, and a caret beside the character marked with ``CaretMark``, as tall as its line's type,
/// the way a system field draws its insertion point, on whatever line the words have wrapped it to; and behind words
/// marked with ``SelectedMark`` a wash of the caret's colour, as a system field draws what is selected.
struct CaretRenderer: TextRenderer {
  /// The caret's colour.
  let tint: Color
  /// The caret's width.
  let width: CGFloat

  func draw(layout: Text.Layout, in context: inout GraphicsContext) {
    for line in layout {
      for run in line {
        if run[SelectedMark.self] != nil {
          context.fill(Path(run.typographicBounds.rect), with: .color(tint.opacity(TypingRowLayout.selected)))
        }
        context.draw(run)
        if let caret = caret(in: run) {
          context.fill(Path(caret), with: .color(tint))
        }
      }
    }
  }

  /// Where the caret stands: past its character on the side the run goes on to, or before it on the side it comes from,
  /// so on the left of a Hebrew or an Arabic letter it stands after.
  ///
  /// - Parameter run: A run of the text as laid out.
  /// - Returns: The caret; nil where the run holds no mark.
  func caret(in run: Text.Layout.Run) -> CGRect? {
    guard let mark = run[CaretMark.self] else {
      return nil
    }
    let bounds = run.typographicBounds.rect
    let isRight = mark.after == (run.layoutDirection == .leftToRight)
    return CGRect(x: isRight ? bounds.maxX : bounds.minX, y: bounds.minY, width: width, height: bounds.height)
  }
}
