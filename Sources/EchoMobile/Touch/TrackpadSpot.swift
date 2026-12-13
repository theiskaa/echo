import CoreGraphics
import EchoUI

/// What one finger in Trackpad mode is for, by where it landed in the picture's room. Where a pad stands under the
/// picture, the picture is where the eye aims: a touch there places the pointer under it and clicks nothing, and the
/// pad's corner is its own (``PadPlaces``), whose tap right-clicks. Anywhere else, beside the picture or on the rest of
/// the pad, and everywhere where no pad shows, as zoomed or held sideways, the finger moves the pointer as on a
/// trackpad. Pure.
nonisolated enum TrackpadSpot: Equatable {
  /// On the picture, over a pad: the pointer goes where the finger is.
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
  ///   - places: The places on the pad under the picture; nil where no pad shows.
  /// - Returns: What it is for.
  static func of(_ point: CGPoint, picture: CGRect, places: PadPlaces?) -> Self {
    guard let places else {
      return .pad
    }
    if picture.contains(point) {
      return .picture
    }
    switch places.place(of: point) {
    case .corner: return .corner
    case .pad: return .pad
    }
  }
}
