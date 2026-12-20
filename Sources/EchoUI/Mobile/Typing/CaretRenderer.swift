import SwiftUI

/// Draws text as it lays out, and a caret beside the character marked with ``CaretMark``, as tall as its line's type,
/// the way a system field draws its insertion point, on whatever line the words have wrapped it to.
struct CaretRenderer: TextRenderer {
  /// The caret's colour.
  let tint: Color
  /// The caret's width.
  let width: CGFloat

  func draw(layout: Text.Layout, in context: inout GraphicsContext) {
    for line in layout {
      for run in line {
        context.draw(run)
        if let mark = run[CaretMark.self] {
          let bounds = run.typographicBounds.rect
          let x = mark.after ? bounds.maxX : bounds.minX
          let caret = CGRect(x: x, y: bounds.minY, width: width, height: bounds.height)
          context.fill(Path(caret), with: .color(tint))
        }
      }
    }
  }
}
