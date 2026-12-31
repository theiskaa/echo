/// What the person does with full screen on iOS, but for going in and out (``MainEvent/toggleFullScreen``) and sliding
/// a finger in from a side, which the picture takes: Got It on the note that says how it works, and the choices in
/// Settings › Full Screen, each by its place.
public enum FullScreenEvent: Equatable, Sendable {
  /// Pressed Got It on the note that says how it works.
  case understood
  /// Whether the sides stand for good, as with VoiceOver, told as full screen shows and as that changes.
  case stays(Bool)
  /// Nothing at the sides was used for a while, so they go.
  case rested
  /// Tapped the handle at a side, or slid it in.
  case brought(StageStand.Side)
  /// What a side brings.
  case brings(StageStand.Side, Int)
  /// When the sides go away.
  case goes(Int)
  /// What moves the picture to the rest of the Mac's screen.
  case moves(Int)
  /// Whether a Mac opens in full screen.
  case opensFull(Bool)
  /// Whether a handle stands at each side.
  case handles(Bool)
  /// Has how it works said again.
  case teachAgain
}
