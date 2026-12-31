import SwiftUI

/// The side of a fold something in full screen stands on, as on a Duo half open, so none of it lies on the crease: the
/// card of what the person says (``TalkCardLayout``), and the notes (``FullScreenSides``). Pure.
enum FoldSide {
  /// The part of a room on a point's side of a fold down through it, and of one across it.
  ///
  /// - Parameters:
  ///   - point: The point; right on a fold's middle it counts as past it.
  ///   - room: The room's size.
  ///   - folds: The places where the display divides, with their margins, in the room's space; none while it is flat.
  /// - Returns: The part; the whole room with no fold through it.
  static func part(at point: CGPoint, of room: CGSize, folds: [CGRect]) -> CGRect {
    let across = span(at: point.x, of: room.width, fold: KeyRowParting.fold(folds, width: room.width))
    let down = span(at: point.y, of: room.height, fold: PictureRoom.fold(folds, height: room.height))
    return CGRect(
      x: across.lowerBound,
      y: down.lowerBound,
      width: across.upperBound - across.lowerBound,
      height: down.upperBound - down.lowerBound
    )
  }

  private static func span(
    at place: CGFloat,
    of length: CGFloat,
    fold: ClosedRange<CGFloat>?
  ) -> ClosedRange<CGFloat> {
    guard let fold else {
      return .zero...length
    }
    return place < (fold.lowerBound + fold.upperBound) / 2 ? .zero...fold.lowerBound : fold.upperBound...length
  }
}
