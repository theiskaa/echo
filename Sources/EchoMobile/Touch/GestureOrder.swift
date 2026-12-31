import EchoUI

/// The order of the stage's gestures: for any two, whether they recognize together, one waits for the other to fail,
/// or only the first to recognize acts, which is the rest. Gestures of different finger counts recognize together, so
/// fingers that land a moment apart never fail the gesture of all of them by beginning one of fewer; which of them
/// acts is the count's to say (``FingerGestures``). A trackpad's or mouse's never share a touch with a finger's, so
/// they run beside every one, and the system's own are never held up by the stage's, but for its swipe back: Touch
/// mode's slide and edge swipe wait for it, it waits for a trackpad's scroll, and it takes a finger from every gesture
/// of the stage's, so a page on its way back sends the Mac nothing. And which are on, by control and the mode. Pure.
nonisolated enum GestureOrder {
  // Each gesture that waits for another to fail, and the one it waits for: a tap for the hold, so a lift before it
  // fails the hold at once and the tap isn't delayed; three fingers' tap for their swipe, so a swipe that stalls
  // doesn't look a word up; the scroll view's pan and Touch mode's slide for the edge swipe, which fails at once
  // outside the bands; two fingers' pan of the picture for their swipe from the right edge, which in Touch mode fails
  // at once outside its band; one finger's gestures that move for the swipe at a side in full screen, which is off
  // everywhere else; Touch mode's slide and edge swipe for iOS's swipe back, which while controlling takes
  // only a finger that lands at the window's edge; and that for a trackpad's scroll, which begins only as the Mac's.
  private static let waiting: [StageGesture: Set<StageGesture>] = [
    .tap: [.hold],
    .twoFingerTap: [.twoFingerHold],
    .threeFingerTap: [.threeFingerSwipe],
    .pictureScroll: [.edgeSwipe, .sideSwipe],
    .slide: [.edgeSwipe, .sideSwipe, .swipeBack],
    .edgeSwipe: [.sideSwipe, .swipeBack],
    .picturePan: [.twoFingerScroll],
    .swipeBack: [.pointerScroll],
  ]
  // The pairs of one finger count that recognize together: two fingers' scroll and the picture's pan each beside the
  // pinch, as the fingers' travel and spread decide between them (``TwoFingerPan``).
  private static let pairs: [Set<StageGesture>] = [[.twoFingerScroll, .pinch], [.picturePan, .pinch]]

  /// Whether two gestures recognize together: a trackpad's or mouse's beside any, the system's beside any, fingers'
  /// of different counts, as the count decides which of them acts, and two fingers' scroll and the picture's pan under
  /// two fingers beside the pinch, as ``TwoFingerPan`` decides between those. iOS's swipe back recognizes with no
  /// finger's, the watch of every finger among them, which so lets go of the finger as it begins, nor with a trackpad's
  /// scroll or, while controlling, a mouse's press, which are the Mac's.
  ///
  /// - Parameters:
  ///   - gesture: One gesture.
  ///   - other: The other.
  ///   - controlling: Whether the person controls the Mac.
  /// - Returns: Whether they do.
  static func together(_ gesture: StageGesture, _ other: StageGesture, controlling: Bool) -> Bool {
    let pair: Set = [gesture, other]
    guard !pair.contains(.swipeBack) else {
      return !pair.isDisjoint(with: [.pointerDevice, .system]) || pair.contains(.pointerPress) && !controlling
    }
    guard let fingers = gesture.fingers, let others = other.fingers else {
      return true
    }
    return fingers != others || pairs.contains(pair)
  }

  /// Whether a gesture waits for another to fail before it recognizes. While watching the tap, whose hint can afford
  /// it, also waits for the double tap; while controlling nothing waits for it, so a double click is never delayed.
  ///
  /// - Parameters:
  ///   - gesture: The gesture that may wait.
  ///   - other: The one it may wait for.
  ///   - controlling: Whether the person controls the Mac.
  /// - Returns: Whether it waits.
  static func waits(_ gesture: StageGesture, for other: StageGesture, controlling: Bool) -> Bool {
    waiting[gesture]?.contains(other) == true || gesture == .tap && other == .doubleTap && !controlling
  }

  /// Whether a gesture is on. While watching only what acts here: the tap that shows the hint, the pinch, and one
  /// finger's pan of the picture at 100%. While controlling, every gesture of two or three fingers, and in Touch mode
  /// one finger's tap, hold, swipe in from an edge and slide, and the picture's pan under two fingers. In Trackpad
  /// mode one finger's stroke is no gesture's: its own samples decide it (``OneFinger``).
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - controlling: Whether the person controls the Mac.
  ///   - mode: How a finger points.
  ///   - sides: Whether a swipe at a side is asked for, as in full screen.
  /// - Returns: Whether it is on.
  static func isOn(_ gesture: StageGesture, controlling: Bool, mode: TouchMode, sides: Bool = false) -> Bool {
    switch gesture {
    case .sideSwipe: sides
    case .pinch, .pointerDevice, .pointerPress, .pointerScroll, .watch, .swipeBack, .system: true
    case .tap: !controlling || mode == .touch
    case .doubleTap: !controlling
    case .pictureScroll: !controlling
    case .hold, .edgeSwipe, .slide, .picturePan: controlling && mode == .touch
    case .twoFingerTap, .twoFingerHold, .twoFingerScroll, .threeFingerTap, .threeFingerSwipe: controlling
    }
  }

  /// Whether a finger that lands in the room around the picture, beside it, reaches a gesture: the zoom's, the pinch
  /// and the double tap, and the watch of every finger, in every mode; the rest only while the person controls the
  /// Mac in Trackpad mode, where a finger moves the pointer and taps at it wherever it lands. In Touch mode, and while
  /// watching, a tap beside the picture does nothing.
  ///
  /// - Parameters:
  ///   - gesture: The gesture.
  ///   - controlling: Whether the person controls the Mac.
  ///   - mode: How a finger points.
  /// - Returns: Whether it does.
  static func reachesBeside(_ gesture: StageGesture, controlling: Bool, mode: TouchMode) -> Bool {
    [.pinch, .doubleTap, .watch].contains(gesture) || controlling && mode == .trackpad
  }

  /// Whether two fingers moving scroll the Mac: in Trackpad mode, as on a Mac's trackpad. In Touch mode one finger
  /// scrolls and two pan the zoomed picture, so their pan of the Mac's begins only as a swipe in from the right edge.
  ///
  /// - Parameter mode: How fingers point.
  /// - Returns: Whether they do.
  static func twoFingersScroll(_ mode: TouchMode) -> Bool {
    mode == .trackpad
  }

  /// Whether a gesture of the stage takes a touch that landed on a control over the picture, the zoom hint or the
  /// map: none but the watch of every finger, which counts a finger there among those down; a Pencil's or a pointer's
  /// touch there is the control's alone, so it never presses the Mac under it.
  ///
  /// - Parameters:
  ///   - watches: Whether the gesture is the watch of every finger.
  ///   - direct: Whether the touch is a finger's.
  /// - Returns: Whether it takes it.
  static func takesAside(watches: Bool, direct: Bool) -> Bool {
    watches && direct
  }
}
