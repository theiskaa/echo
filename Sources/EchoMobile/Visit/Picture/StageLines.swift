/// What the stage says over a visit's picture now, beyond what the visit draws: whether the control note shows, or the
/// tip about the Mac trackpad's gestures in its place, the line due about how the scene last left, and how many times a
/// line has been asked to play.
nonisolated struct StageLines: Equatable {
  /// Whether the control note shows, as Echo took control for something the person asked for, or the lesson runs.
  var noteShown = false
  /// Whether the tip about the Mac trackpad's gestures shows, in the control note's place, just after it.
  var gestureTip = false
  /// The line about switching the Mac's apps or opening its Spotlight, for the visit it is due over.
  var switchLine: SwitchHint?
  /// The visit this device came back to after a while, until another comes.
  var away: AwayReturn?
  /// How many times a line has been asked to play: each new one plays.
  var plays = 0
}
