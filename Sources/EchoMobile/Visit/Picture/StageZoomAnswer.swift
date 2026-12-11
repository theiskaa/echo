/// What the stage says to a zoom the pane asks of it.
nonisolated enum StageZoomAnswer: Equatable {
  /// It zooms there, on its settle spring.
  case zooms
  /// A zoom of its own is under way, a pinch or a settle: the zoom asked waits until that one rests, so nothing changes
  /// the zoom under the fingers.
  case busy
  /// No stage in a window shows the picture to zoom: the pane takes the zoom at once.
  case noStage
}
