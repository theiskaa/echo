import CoreGraphics
import EchoUI

/// What the stage knows of the visit's picture now, which the window draws it from (``MobilePicturePresenter``): the
/// shown display's shape, the lines over it, how far it rises and how much of its foot is covered, what the person
/// last used on it, the zoom, the trackpad's room, lesson and pad, and the chrome the room last settled by. Each is as
/// the stage has it, before the window decides what shows; with no stage, all are empty.
nonisolated struct PictureFacts: Equatable {
  /// The size in pixels of the display the visit's picture shows, once known.
  var shape: CGSize?
  /// What the stage says over the picture beyond what the visit draws.
  var lines = StageLines()
  /// How far the picture's card rises at Fit, clear of a keyboard.
  var lift: CGFloat = 0
  /// How much of the picture's foot the keys row or a keyboard covers, which the notes stand above.
  var footCover: CGFloat = 0
  /// What the person last used on the picture, which the note and the hint talk to.
  var last: LastInput?
  /// Whether the zoom is neither Fit nor 100%, so the bar's capsule shows neither chosen.
  var between = false
  /// Whether the picture's room is laid out as a trackpad, watching or controlling.
  var trackpadRoom = false
  /// The visit's chrome as it last settled the picture's room (``SettledChrome``).
  var settled: ViewerChromeState?
  /// The trackpad lesson's step under way, while the person practises it on the trackpad.
  var lesson: PadGesture?
  /// How many taps clicked on the trackpad, each of which dips its pad.
  var padPresses = 0
  /// Whether the drag lock holds the trackpad's button down.
  var padLocked = false
  /// How tall the stage shows the picture while zoomed past Fit.
  var shownHeight: CGFloat?
  /// How far past Fit the zoom is while the trackpad stays under the picture.
  var zoomedPad: ZoomedPad?
  /// Whether a zoom past Fit moves the picture now, by fingers or as it settles.
  var zoomMoves = false
}
