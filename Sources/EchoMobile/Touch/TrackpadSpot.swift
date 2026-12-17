import CoreGraphics
import EchoUI

/// What one finger in Trackpad mode is for, by where it landed in the picture's room. Where a pad stands under the
/// picture in a roomy room held upright (``RoomyRoom``), as an iPad's or the open Duo's, the picture is where the eye
/// aims: a touch there places the pointer under it and clicks nothing. In a room under that, as a phone's or the
/// folded Duo's, and in any room held sideways, the picture is the pad's too, so a finger on it never moves the
/// pointer to where it is; where the picture is the pad itself (``PicturePad``), as beside the rail or on an iPad held
/// sideways, its outer foot corner is the pad's corner. The pad's corner is its own (``PadPlaces``), whose tap
/// right-clicks. Anywhere else, beside the picture or on the rest of the pad, and everywhere where no pad shows, the
/// finger moves the pointer as on a trackpad. Pure.
nonisolated enum TrackpadSpot: Equatable {
  /// On the picture, over a pad in a roomy room held upright: the pointer goes where the finger is.
  case picture
  /// The pad's corner: a tap right-clicks at the pointer.
  case corner
  /// The trackpad: the finger moves the pointer.
  case pad

  /// Where a finger that landed at `point` is.
  ///
  /// - Parameters:
  ///   - point: Where it landed, in the room's points.
  ///   - picture: Where the picture stands in the room.
  ///   - places: The places on the pad, under the picture or on it; nil where no pad shows.
  ///   - room: The picture's whole room, whose size and way up say whether the picture places the pointer.
  /// - Returns: What it is for.
  static func of(_ point: CGPoint, picture: CGRect, places: PadPlaces?, room: CGSize) -> Self {
    guard let places else {
      return .pad
    }
    if picture.contains(point), placesPointer(in: room) {
      return .picture
    }
    switch places.place(of: point) {
    case .corner: return .corner
    case .pad: return .pad
    }
  }

  // Whether a finger on the picture over a pad places the pointer in a room: roomy, and held upright.
  private static func placesPointer(in room: CGSize) -> Bool {
    RoomyRoom.holds(room) && room.height > room.width
  }
}
