import CoreGraphics
import EchoWire

/// Which window of the Mac's the picture goes to, or stands at, and whether the zoom that shows is one taken for a
/// window rather than the person's own, as it is from when the picture went to one until they zoom by hand or another
/// display opens at its own. Pure.
nonisolated struct WindowAim: Equatable {
  /// What the Mac's word of where an opened window stands comes to.
  enum Answer: Equatable {
    /// The picture goes there.
    case goes
    /// It goes to no window any more.
    case leaves
    /// Nothing changes.
    case stays
  }

  /// What a display that comes on opens at.
  enum Opening: Equatable {
    /// The zoom kept for it.
    case kept
    /// Fit, until the window it was switched to for is back in sight.
    case fit
    /// The window it was switched to for.
    case window(StageWindow)
  }

  /// The window; nil while the picture goes to none and stands at none.
  private(set) var window: StageWindow?
  /// Whether the zoom that shows was taken for a window, so it isn't kept for the display.
  private(set) var holdsZoom = false

  /// The person chose a window.
  ///
  /// - Parameters:
  ///   - id: Its id on the Mac.
  ///   - place: Its place on its display as the Mac listed it, as shares of it.
  ///   - display: The display.
  mutating func choose(_ id: UInt32, listed place: CGRect, on display: UInt32) {
    window = StageWindow(id: id, display: display, place: place)
  }

  /// The picture goes to no window any more, and stays as it is.
  mutating func leave() {
    window = nil
  }

  /// The Mac says where a window it opened stands now. One the picture went to already, as listed, is gone to again;
  /// not one the person panned away from, or another than the one chosen; and one that moved to another display
  /// meanwhile, or didn't open, is left.
  ///
  /// - Parameter word: The window and where it stands; nil where what was chosen didn't open.
  /// - Returns: What it comes to.
  mutating func placed(_ word: WindowPlaced?) -> Answer {
    guard let word else {
      return window?.isReached ?? true ? .stays : .leaves
    }
    guard let window, window.id == word.window, !window.isPanned else {
      return .stays
    }
    guard word.display == window.display else {
      return .leaves
    }
    self.window?.place = word.place.shares
    return .goes
  }

  /// A display comes on.
  ///
  /// - Parameter display: Its number.
  /// - Returns: What it opens at.
  mutating func opens(_ display: UInt32) -> Opening {
    guard let window, !window.isReached, window.display == display else {
      leave()
      holdsZoom = false
      return .kept
    }
    holdsZoom = true
    // What the person panned was the display before.
    self.window?.isPanned = false
    guard window.isInSight else {
      return .fit
    }
    reached()
    return .window(window)
  }

  /// The picture went to the window.
  mutating func reached() {
    window?.isReached = true
    holdsZoom = true
  }

  /// The person panned the picture.
  mutating func panned() {
    window?.isPanned = true
  }

  /// The pointer moved the view, which takes it from no window it is still on its way to.
  mutating func pushed() {
    if window?.isReached == true {
      panned()
    }
  }

  /// The person zoomed by hand: the zoom is theirs, and the picture stands at no window.
  mutating func zoomedByHand() {
    leave()
    holdsZoom = false
  }
}
