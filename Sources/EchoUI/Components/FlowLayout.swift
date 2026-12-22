import SwiftUI

/// What it holds in lines from the leading edge, each at its own size, a new line begun where the next doesn't fit:
/// the keys of a part in Customize Keys.
struct FlowLayout: Layout {
  /// Between two side by side, and between two lines.
  let spacing: CGFloat

  /// Where each of `sizes` stands in lines `width` wide, `spacing` apart: on its line after the one before it, or
  /// first on a new line where it would pass the width. One wider than the width stands alone on its line.
  static func origins(of sizes: [CGSize], in width: CGFloat, spacing: CGFloat) -> [CGPoint] {
    var next = CGPoint.zero
    var line: CGFloat = 0
    return sizes.map { size in
      if next.x > 0, next.x + size.width > width {
        next = CGPoint(x: 0, y: next.y + line + spacing)
        line = 0
      }
      let origin = next
      next.x += size.width + spacing
      line = max(line, size.height)
      return origin
    }
  }

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
    let origins = Self.origins(of: sizes, in: proposal.width ?? .infinity, spacing: spacing)
    var whole = CGSize.zero
    for (origin, size) in zip(origins, sizes) {
      whole.width = max(whole.width, origin.x + size.width)
      whole.height = max(whole.height, origin.y + size.height)
    }
    return whole
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
    let origins = Self.origins(of: sizes, in: bounds.width, spacing: spacing)
    for (subview, origin) in zip(subviews, origins) {
      subview.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
    }
  }
}

#if DEBUG
  #Preview("Seven keys in a narrow column") {
    FlowLayout(spacing: KeyRowLayout.editorGap) {
      ForEach(PreviewStates.keyRowEditor.parts.flatMap(\.rows)) { row in
        KeyTile(cap: row.cap)
      }
    }
    .frame(width: PreviewStates.phoneWidth / 2, alignment: .leading)
    .padding()
    .background(Colors.listCard)
  }
#endif
