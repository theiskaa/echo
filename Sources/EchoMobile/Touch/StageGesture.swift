import CoreGraphics
import EchoUI

/// Each of the stage's gestures by what it does, as ``GestureOrder`` orders them and the stage sets them up.
nonisolated enum StageGesture: CaseIterable {
  /// One finger's tap: a click where it lands, or at the pointer in Trackpad mode; while watching, the hint.
  case tap
  /// One finger's double tap while watching: the picture zooms to 100% about it, and from any zoom past Fit back to
  /// Fit; held after the tap and dragged, up zooms in and down zooms out, about the tap.
  case doubleTap
  /// One finger's touch and hold: the button goes down, a drag follows the finger, and the lift lets it up.
  case hold
  /// One finger's swipe in from an edge of the picture, in Touch mode.
  case edgeSwipe
  /// One finger moving Trackpad mode's pointer.
  case pointerMove
  /// The 100% scroll view's own pan, one finger panning the picture here.
  case pictureScroll
  /// Two fingers' tap: the secondary click.
  case twoFingerTap
  /// Two fingers' touch and hold: a secondary drag.
  case twoFingerHold
  /// Two fingers scrolling the Mac.
  case twoFingerScroll
  /// A pinch of fingers or of a trackpad, switching the picture between Fit and 100%.
  case pinch
  /// Three fingers' tap: Look Up.
  case threeFingerTap
  /// Three fingers' swipe: the desktops, Mission Control and the app's windows.
  case threeFingerSwipe
  /// What a trackpad, a mouse or the Pencil does, its hover, presses, clicks and scrolls: never a finger's touch.
  case pointerDevice
  /// One the stage didn't make, as the system's own or a view's inside it.
  case system

  /// ``KeyRowLayout/hold``.
  static let holdTime = KeyRowLayout.hold
  /// How far a finger may drift before a hold presses, in points: one that slips farther was a swipe. Unmeasured.
  static let holdSlack: CGFloat = 10
  /// How far a finger may drift and still tap, in points, as far as a hold's: Trackpad mode's pointer moves only for
  /// the travel past it, so a tap that slid never nudges it.
  static let tapSlack = holdSlack
  /// How long a touch may last and still tap in Trackpad mode: a tap on a Mac's trackpad is shorter, and a finger
  /// that rests longer, short of the slack, nudges the pointer instead. Unmeasured.
  static let tapTime = Duration.milliseconds(250)
  /// The fingers of the Mac trackpad's system gestures: three, as four can't be had on an iPad, which cancels them.
  static let systemFingers = 3

  /// How many fingers it takes; none for a trackpad's or mouse's.
  var fingers: Int? {
    switch self {
    case .tap, .doubleTap, .hold, .edgeSwipe, .pointerMove, .pictureScroll: 1
    case .twoFingerTap, .twoFingerHold, .twoFingerScroll, .pinch: 2
    case .threeFingerTap, .threeFingerSwipe: Self.systemFingers
    case .pointerDevice, .system: nil
    }
  }
}
