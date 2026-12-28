@testable import EchoHost

extension Picture {
  /// Whether a filter update runs now.
  var isUpdating: Bool {
    life.updating
  }

  /// Whether a filter update is owed, as the windows to leave out changed while one ran.
  var owesUpdate: Bool {
    life.owesUpdate
  }

  /// How many times the windows to leave out changed, as the picture heard them, in whatever order they came.
  var windowChanges: Int {
    life.changesHeard
  }

  /// Whether the picture stopped, or didn't start, over a window that must reach no viewer, to run again once none of
  /// those it stopped over is left.
  var stoppedForWindow: Bool {
    life.stoppedForWindow
  }
}
