/// What the stage says to a zoom the pane asks of it.
nonisolated enum StageZoomAnswer: Equatable {
  /// It zooms there, on its settle spring; a settle already under way is sent on there.
  case zooms
  /// Fingers or a trackpad move its zoom: the zoom is theirs, and the one asked is let go, so nothing changes the zoom
  /// under the fingers.
  case held
  /// No stage in a window shows the picture to zoom: the pane takes the zoom at once.
  case noStage
}
