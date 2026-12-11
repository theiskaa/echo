/// Touch in Settings on iOS: how fingers point on a Mac the person picked no way for, and the way to the gestures on
/// the Mac's picture.
public struct MobileTouchSettingsState: Equatable, Sendable {
  /// "Pointing", over the choice.
  public var pointingTitle: String
  /// Automatically, Touch or Trackpad.
  public var pointing: PointingTilesState
  /// Under it: what Automatically does, and that a Mac's own pick wins.
  public var pointingFootnote: String
  /// "Gestures", the row that opens the list of gestures.
  public var gestures: String

  /// Creates the page.
  public init(pointingTitle: String, pointing: PointingTilesState, pointingFootnote: String, gestures: String) {
    self.pointingTitle = pointingTitle
    self.pointing = pointing
    self.pointingFootnote = pointingFootnote
    self.gestures = gestures
  }
}
