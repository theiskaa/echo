import CoreGraphics
import EchoUI

/// The trackpad under the picture as a zoom past Fit keeps it: the room it leaves the picture, and how far past Fit.
extension StagePane {
  /// The picture's room and the pad under it at a zoom past Fit, while the room is a trackpad that has a pad at Fit
  /// (``PadRoom``); nil otherwise, when the picture has all the room above the keys row or a fold past Fit, as also
  /// where it fills the room.
  ///
  /// - Parameter zoom: The zoom, in screen points for each of the Mac's points.
  /// - Returns: The two.
  func padSplit(at zoom: CGFloat) -> (picture: CGRect, pad: CGRect?)? {
    padSplit(at: zoom, in: room)
  }

  /// As ``padSplit(at:)`` says, in a room of the pane's own shape.
  ///
  /// - Parameters:
  ///   - zoom: The zoom, in screen points for each of the Mac's points.
  ///   - room: The room.
  /// - Returns: The two.
  func padSplit(at zoom: CGFloat, in room: PictureRoom?) -> (picture: CGRect, pad: CGRect?)? {
    guard input.roomIsTrackpad, let room, !room.fills, let shape, let fit, fit > 0 else {
      return nil
    }
    return PadRoom.split(
      in: room.fitting,
      display: shape,
      zoom: zoom / fit,
      cover: room.cover,
      halves: room.halves
    )
  }

  /// How far past Fit the zoom is while the trackpad stays under the picture, which the window draws the pad by; nil
  /// at Fit, and where the picture has all the room above the keys row or a fold past it.
  var zoomedPad: ZoomedPad? {
    guard let zoomed, let shape, let fit, padSplit(at: zoomed) != nil else {
      return nil
    }
    return ZoomedPad(display: shape, zoom: zoomed / fit)
  }
}
