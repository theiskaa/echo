import CoreGraphics
import EchoUI

/// The trackpad under the picture as a zoom past Fit keeps it: the room it leaves the picture, and how far past Fit.
extension StagePane {
  /// The picture's room and the pad under it at a zoom past Fit, while the room is a trackpad that has a pad at Fit
  /// (``PadRoom``); nil otherwise, when the picture has the whole room past Fit.
  ///
  /// - Parameter zoom: The zoom, in screen points for each of the Mac's points.
  /// - Returns: The two.
  func padSplit(at zoom: CGFloat) -> (picture: CGRect, pad: CGRect?)? {
    guard input.roomIsTrackpad, let room, let shape, let fit, fit > 0 else {
      return nil
    }
    return PadRoom.split(in: room.fitting, display: shape, zoom: zoom / fit, cover: room.cover)
  }

  /// How far past Fit the zoom is while the trackpad stays under the picture, which the window draws the pad by; nil
  /// at Fit, and where the picture has the whole room past it.
  var zoomedPad: ZoomedPad? {
    guard let zoomed, let shape, let fit, padSplit(at: zoomed) != nil else {
      return nil
    }
    return ZoomedPad(display: shape, zoom: zoomed / fit)
  }

  /// Where the picture's view stands at a zoom past Fit while the trackpad stays under it, and how much of it shows:
  /// all of it but what a keyboard covers of its foot.
  ///
  /// - Parameter zoom: The zoom, in screen points for each of the Mac's points.
  /// - Returns: The frame and the size of what shows; nil where the picture has the whole room past Fit.
  func padStands(at zoom: CGFloat) -> (frame: CGRect, shown: CGSize)? {
    guard let picture = padSplit(at: zoom)?.picture else {
      return nil
    }
    let covered = room?.cover.map { max(.zero, picture.maxY - $0) } ?? .zero
    return (picture, CGSize(width: picture.width, height: max(.zero, picture.height - covered)))
  }

  /// How much of the picture's foot a keyboard covers past Fit while the trackpad stays under it, which ends above
  /// the keys row; nil where the picture has the whole room past Fit, its foot under the row.
  var padCovered: CGFloat? {
    guard let zoomed, let stands = padStands(at: zoomed) else {
      return nil
    }
    return stands.frame.height - stands.shown.height
  }
}
