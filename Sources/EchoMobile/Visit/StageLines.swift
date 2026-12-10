/// What the stage says over a visit's picture now, beyond what the visit draws: whether the control note shows, the
/// line due about how the scene last left, and how many times a line has been asked to play.
nonisolated struct StageLines: Equatable {
  /// Whether the control note shows, as control first begins in a visit.
  var noteShown = false
  /// The line about switching the Mac's apps or opening its Spotlight, for the visit it is due over.
  var switchLine: SwitchHint?
  /// How many times a line has been asked to play: each new one plays.
  var plays = 0
}
