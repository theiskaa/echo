import CoreGraphics

/// The window of the Mac's the person chose, which the picture goes to and stands at until they zoom by hand or another
/// display shows. Pure.
nonisolated struct StageWindow: Equatable {
  /// Its id on the Mac.
  let id: UInt32
  /// The display it is on.
  let display: UInt32
  /// Its place on that display, as shares of it: as the Mac listed it, then as it says it stands once opened.
  var place: CGRect
  /// Whether the picture went to it, rather than being about to.
  var isReached = false
  /// Whether the person panned the picture since, so it isn't taken back to the window by itself.
  var isPanned = false

  /// Whether it is in sight there, and not parked out of the way, as until the Mac brings it back.
  var isInSight: Bool {
    WindowZoom.isInSight(place)
  }

  /// The middle of it, as shares of the display.
  var middle: CGPoint {
    CGPoint(x: place.midX, y: place.midY)
  }
}
