import SwiftUI

/// The scan sheet's parts on a phone held sideways: the camera at the leading side, and beside it how to scan over
/// Type Its Name Instead, the two together in the middle of its height. They come in the order they stand in upright:
/// how to scan, the camera, the button.
struct ScanBesideLayout: Layout {
  /// Between the camera and what stands beside it, and between those two.
  let gap: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = proposal.replacingUnspecifiedDimensions().width
    let column = column(in: width)
    let heights = subviews.map { $0.sizeThatFits(column).height }
    guard heights.count > 1 else {
      return CGSize(width: width, height: heights.first ?? .zero)
    }
    return CGSize(width: width, height: max(heights[1], words(heights)))
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let column = column(in: bounds.width)
    let heights = subviews.map { $0.sizeThatFits(column).height }
    guard heights.count > 1, let width = column.width else {
      return
    }
    subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: column)
    let top = bounds.midY - words(heights) / 2
    let middle = bounds.maxX - width / 2
    subviews[0].place(at: CGPoint(x: middle, y: top), anchor: .top, proposal: column)
    if subviews.count > 2 {
      subviews[2].place(at: CGPoint(x: middle, y: top + heights[0] + gap), anchor: .top, proposal: column)
    }
  }

  // Half the room, as the camera has and what stands beside it.
  private func column(in width: CGFloat) -> ProposedViewSize {
    ProposedViewSize(width: max(.zero, (width - gap) / 2), height: nil)
  }

  // How tall the words and the button stand together.
  private func words(_ heights: [CGFloat]) -> CGFloat {
    heights[0] + (heights.count > 2 ? gap + heights[2] : .zero)
  }
}
