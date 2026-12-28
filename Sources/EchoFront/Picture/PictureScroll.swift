import CoreGraphics

/// How a zoomed picture scrolls in the room that shows it: its size, and the room on each side while it is smaller than
/// what shows, across and down. Each front end lays its picture out and gives this, so the rules of where a zoom rests
/// keep the picture in its room the same way everywhere. Pure.
package struct PictureScroll: Equatable {
  /// The picture's size, in points.
  package let size: CGSize
  /// The room on each side of the picture while it is smaller than what shows, across and down, in points.
  package let margin: CGSize
  /// The room after the picture across, where that isn't as much as before it.
  package let trailing: CGFloat

  /// Creates the scroll.
  ///
  /// - Parameters:
  ///   - size: The picture's size, in points.
  ///   - margin: The room on each side of the picture while it is smaller than what shows, across and down, in points.
  ///   - trailing: The room after it across; as much as before it unless said.
  package init(size: CGSize, margin: CGSize, trailing: CGFloat? = nil) {
    self.size = size
    self.margin = margin
    self.trailing = trailing ?? margin.width
  }

  /// The scroll offset nearest to `wanted` that keeps the picture in what shows: zoomed no farther than its edges, with
  /// the margins either side while it is smaller than what shows.
  ///
  /// - Parameters:
  ///   - wanted: The offset asked for.
  ///   - room: What shows, in points.
  /// - Returns: The offset.
  package func offset(_ wanted: CGPoint, room: CGSize) -> CGPoint {
    let low = CGPoint(x: -margin.width, y: -margin.height)
    let high = CGPoint(
      x: max(low.x, size.width - room.width + trailing),
      y: max(low.y, size.height - room.height + margin.height)
    )
    return CGPoint(x: min(max(wanted.x, low.x), high.x), y: min(max(wanted.y, low.y), high.y))
  }
}
