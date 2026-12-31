import CoreGraphics
import EchoUI

/// Each of the stage's gestures by what it does, as ``GestureOrder`` orders them and the stage sets them up.
nonisolated enum StageGesture: CaseIterable {
  /// One finger's tap in Touch mode: a click where it lands; while watching, the hint.
  case tap
  /// One finger's double tap while watching: the picture zooms to 100% about it, and from any zoom past Fit back to
  /// Fit; held after the tap and dragged, up zooms in and down zooms out, about the tap.
  case doubleTap
  /// One finger's touch and hold in Touch mode: a still lift right-clicks where it is, and a move drags from there
  /// (``TouchHold``).
  case hold
  /// One finger's swipe in from a side of the picture in full screen, or back out beside what stands there
  /// (``SideSwipe``).
  case sideSwipe
  /// One finger's swipe in from an edge of the picture, in Touch mode.
  case edgeSwipe
  /// One finger sliding in Touch mode: the Mac scrolls under it, and coasts after a flick.
  case slide
  /// The 100% scroll view's own pan while watching, one finger panning the picture here.
  case pictureScroll
  /// The 100% scroll view's own pan while the person controls the Mac in Touch mode, two fingers panning the picture,
  /// as one finger is the Mac's.
  case picturePan
  /// Two fingers' tap: the secondary click.
  case twoFingerTap
  /// Two fingers' touch and hold: a secondary drag.
  case twoFingerHold
  /// Two fingers scrolling the Mac in Trackpad mode, and in either mode their swipe in from the right edge.
  case twoFingerScroll
  /// A pinch of fingers or of a trackpad, zooming the picture to any size.
  case pinch
  /// Three fingers' tap: Look Up.
  case threeFingerTap
  /// Three fingers' swipe: the desktops, Mission Control and the app's windows.
  case threeFingerSwipe
  /// What a trackpad, a mouse or the Pencil does, its hover, clicks and pinch: never a finger's touch.
  case pointerDevice
  /// A trackpad's or mouse's primary button, held from down to up.
  case pointerPress
  /// A trackpad's or wheel's scroll.
  case pointerScroll
  /// The watch of every finger, which recognizes nothing.
  case watch
  /// iOS's swipe back, while a page stands behind the one in front.
  case swipeBack
  /// One the stage didn't make, as the system's own or a view's inside it.
  case system

  /// ``KeyRowLayout/hold``.
  static let holdTime = KeyRowLayout.hold
  /// How long one finger rests still in Touch mode before its lift right-clicks rather than clicks: the ring under it
  /// fills over this time, as a Mac with a touch screen and the system's own touch and hold wait.
  static let touchHoldTime = Duration.milliseconds(500)
  /// How far a finger may drift before a hold presses, in points: one that slips farther was a swipe. Unmeasured.
  static let holdSlack: CGFloat = 10
  /// How far a finger may drift and still tap, in points, as far as a hold's: Touch mode's slide goes only for the
  /// travel past it, so a tap that slid never scrolls.
  static let tapSlack = holdSlack
  /// How long a touch may last and still tap: a tap on a Mac's trackpad is shorter, and a finger that rests longer,
  /// short of the slack, moves instead. Unmeasured.
  static let tapTime = Duration.milliseconds(250)
  /// The fingers of the Mac trackpad's system gestures: three, as four can't be had on an iPad, which cancels them.
  static let systemFingers = 3

  /// How many fingers it takes; none for a trackpad's or mouse's, the watch's, and the system's.
  var fingers: Int? {
    switch self {
    case .tap, .doubleTap, .hold, .sideSwipe, .edgeSwipe, .slide, .pictureScroll: 1
    case .twoFingerTap, .twoFingerHold, .twoFingerScroll, .picturePan, .pinch: 2
    case .threeFingerTap, .threeFingerSwipe: Self.systemFingers
    case .pointerDevice, .pointerPress, .pointerScroll, .watch, .swipeBack, .system: nil
    }
  }
}
