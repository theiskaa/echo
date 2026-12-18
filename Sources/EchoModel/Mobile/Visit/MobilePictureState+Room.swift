import CoreGraphics
import Foundation

/// What the picture's room asks of the picture's state, each its own answer: whether its room ends above the keys row,
/// whether it rests at Fit, whether it rests zoomed past Fit, the shape a pinch fits it by, and whether the pad's own
/// marks show on it.
extension MobilePictureState {
  /// Whether the picture's room ends above the keys row: at Fit, and past it where the trackpad stays under the
  /// picture; otherwise at 100% it scrolls in the whole room.
  public var fitsRoom: Bool {
    chrome.scale != .actual || zoomedPad != nil
  }

  /// Whether the picture rests at Fit, where the keys row's place stands under it: not once a zoom past Fit has the
  /// whole room. Fingers that zoom move only the picture, so the row's place stays where it stands till the zoom
  /// comes to rest.
  public var restsAtFit: Bool {
    shownHeight == nil
  }

  /// Whether the picture rests zoomed past Fit, where beside the rail its room runs to the page's outer edge: only once
  /// a zoom rests, so the room never changes under a zoom on its way.
  public var restsZoomed: Bool {
    let past = shownHeight != nil || chrome.scale == .actual
    return past && !zoomMoves
  }

  /// The display's shape a pinch fits the picture by, which the pad follows while the room is a trackpad
  /// (``roomShape``); nil otherwise, where a pinch doesn't move the pad.
  public var pinchShape: CGSize? {
    trackpadRoom ? roomShape : nil
  }

  /// Whether the pad's own marks show on it, its corner and what the drag lock says: on the trackpad the person
  /// controls with, its lesson not on it.
  public var marksPad: Bool {
    trackpadRoom && lesson == nil && watching == nil
  }
}
