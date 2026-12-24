import SwiftUI

/// The keys of a part in Customize Keys: a tile's room each, whatever their own size, as many across as fit, in lines
/// from the leading edge, and the empty place after them, which has the rest of its line, so a key let go there goes to
/// the end. A key dragged in from Add, its name still under its tile, takes no more room than the others, and its tile
/// stands where theirs do. A key from elsewhere over the part opens a place among its keys, which is the empty one's
/// meanwhile, so the part grows no line under the finger.
struct KeyTilesLayout: Layout {
  private static let step = KeyRowLayout.editorTile + KeyRowLayout.editorGap

  /// How many keys are the part's own: more stand in it while one from elsewhere is over it, as the system lays that
  /// one out among them.
  let own: Int

  /// Which place each of what stands in the part has: the keys theirs in order, and the empty one the next after them.
  ///
  /// - Parameters:
  ///   - isEmpty: Whether each is the empty place.
  ///   - own: How many keys are the part's own.
  /// - Returns: The place of each, from the first; nil for the empty one while a key from elsewhere has it.
  static func places(isEmpty: [Bool], own: Int) -> [Int?] {
    let keys = isEmpty.count { !$0 }
    return isEmpty.indices.map { index in
      guard isEmpty[index] else {
        return isEmpty[..<index].count { !$0 }
      }
      return keys > own ? nil : keys
    }
  }

  /// Where a place begins in lines `width` wide, at least one on a line; all on one line in a width that isn't told.
  static func origin(of place: Int, in width: CGFloat?) -> CGPoint {
    let across = width.map { max(1, Int(($0 + KeyRowLayout.editorGap) / step)) } ?? .max
    return CGPoint(x: CGFloat(place % across) * step, y: CGFloat(place / across) * step)
  }

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = proposal.width.flatMap { $0.isFinite ? $0 : nil }
    let origins = Self.places(isEmpty: isEmpty(subviews), own: own)
      .compactMap { $0.map { Self.origin(of: $0, in: width) } }
    let last = (
      x: origins.map(\.x)
        .max(),
      y: origins.map(\.y)
        .max()
    )
    return CGSize(
      width: width ?? last.x.map { $0 + KeyRowLayout.editorTile } ?? .zero,
      height: last.y.map { $0 + KeyRowLayout.editorTile } ?? .zero
    )
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let isEmpty = isEmpty(subviews)
    let places = Self.places(isEmpty: isEmpty, own: own)
    let side = KeyRowLayout.editorTile
    for index in subviews.indices {
      let origin = Self.origin(of: places[index] ?? own, in: bounds.width)
      let corner = CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y)
      if !isEmpty[index] {
        let top = CGPoint(x: corner.x + side / 2, y: corner.y)
        subviews[index].place(at: top, anchor: .top, proposal: ProposedViewSize(width: side, height: side))
      } else if places[index] != nil {
        let line = ProposedViewSize(width: bounds.maxX - corner.x, height: side)
        subviews[index].place(at: corner, proposal: line)
      } else {
        let middle = CGPoint(x: corner.x + side / 2, y: corner.y + side / 2)
        subviews[index].place(at: middle, anchor: .center, proposal: .zero)
      }
    }
  }

  // The empty place is as large as it is let be, where a key's tile has a size of its own.
  private func isEmpty(_ subviews: Subviews) -> [Bool] {
    subviews.map { $0.sizeThatFits(.zero) == .zero }
  }
}

#if DEBUG
  #Preview("The middle's keys and the empty place in a narrow column, and with a key from elsewhere over it") {
    let rows = PreviewStates.keyRowEditor.parts[1].rows
    VStack(spacing: Spacing.l) {
      ForEach([rows.count, rows.count - 1], id: \.self) { own in
        KeyTilesLayout(own: own) {
          ForEach(rows) { row in
            KeyTile(cap: row.cap)
          }
          KeyPlace()
        }
      }
    }
    .frame(width: PreviewStates.phoneWidth / 2, alignment: .leading)
    .padding()
    .background(Colors.listCard)
  }
#endif
