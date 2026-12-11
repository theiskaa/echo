import SwiftUI

/// The trackpad's first-use card: its size, and where it stands in the picture's room, which is the trackpad. Pure.
public enum TrackpadTipLayout {
  /// Where the card stands.
  public enum Place: Equatable, Sendable {
    /// In the room's free space under or beside the picture, centred there, in this frame.
    case room(CGRect)
    /// Over the picture's foot, as a short note, where the room has no space for the card.
    case note
  }

  /// The card's width at most.
  static let width: CGFloat = 320
  /// The narrowest space the card stands in.
  static let least = CGSize(width: 220, height: 150)
  /// The room inside the card's edge.
  static let padding = Spacing.l
  /// The room between its lines.
  static let gap = Spacing.s
  /// Its corner.
  static let corner = Spacing.xl
  /// How far it keeps from the picture and the room's edges.
  static let margin = Spacing.l

  /// Where the card stands: under the picture where the room has space there, else beside it, else as a note over it.
  /// With a keyboard up the room's space ends above what stands on it, so the card never stands behind it.
  ///
  /// - Parameters:
  ///   - room: The picture's room.
  ///   - picture: Where the picture stands in it.
  ///   - cover: The top of what stands on a keyboard at the room's foot, as a height in the room
  ///     (``PictureRoom/cover``); nil while no keyboard is up.
  /// - Returns: The place.
  public static func place(in room: CGSize, picture: CGRect, cover: CGFloat? = nil) -> Place {
    let foot = min(room.height, cover ?? room.height)
    let below = CGRect(x: .zero, y: picture.maxY, width: room.width, height: max(.zero, foot - picture.maxY))
    let beside = CGRect(x: picture.maxX, y: .zero, width: room.width - picture.maxX, height: foot)
    for space in [below, beside] {
      let inside = space.insetBy(dx: margin, dy: margin)
      if inside.width >= least.width, inside.height >= least.height {
        return .room(inside)
      }
    }
    return .note
  }
}
