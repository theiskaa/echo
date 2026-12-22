/// Help › Gestures on iOS: the gestures on the Mac's picture for each way of pointing, Trackpad and Touch, one shown at
/// a time, the one in use until the person chooses the other.
public struct GestureListState: Equatable, Sendable {
  /// "Gestures".
  public var title: String
  /// "Close", what VoiceOver calls the round button that closes it.
  public var close: String
  /// Trackpad's gestures.
  public var trackpad: GestureWayState
  /// Touch's gestures.
  public var touch: GestureWayState
  /// Whether it opens on Touch's: the way in use where it opens.
  public var opensOnTouch: Bool

  /// Creates the list.
  public init(title: String, close: String, trackpad: GestureWayState, touch: GestureWayState, opensOnTouch: Bool) {
    self.title = title
    self.close = close
    self.trackpad = trackpad
    self.touch = touch
    self.opensOnTouch = opensOnTouch
  }

  /// Whether Touch's gestures show.
  ///
  /// - Parameter chosen: Whether the person chose Touch's; nil until they choose.
  /// - Returns: Their choice, or the way it opens on.
  public func showsTouch(_ chosen: Bool?) -> Bool {
    chosen ?? opensOnTouch
  }

  /// The gestures that show.
  ///
  /// - Parameter chosen: Whether the person chose Touch's; nil until they choose.
  /// - Returns: The chosen way's, or those of the way it opens on.
  public func way(touch chosen: Bool?) -> GestureWayState {
    showsTouch(chosen) ? touch : trackpad
  }
}
