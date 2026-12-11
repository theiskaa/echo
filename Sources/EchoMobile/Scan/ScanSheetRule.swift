/// Whether the scan sheet is up, and whether its camera runs. Nothing else decides either: no callback of the camera's,
/// no binding of a view's and no dismissal. The sheet goes up as the person scans, stays up through a read that isn't
/// a code to act on, and comes down at one that is, or as the person puts it away. The camera runs only while the
/// sheet is up and the scene is active, so it stops the moment a read is accepted, as the sheet closes, and as the
/// scene deactivates or goes to the background. Pure.
nonisolated struct ScanSheetRule: Equatable {
  /// Whether the sheet is up.
  private(set) var isUp = false
  // Whether the scene is active.
  private var sceneActive = false

  /// Whether the camera runs.
  var cameraRuns: Bool {
    isUp && sceneActive
  }

  /// The person asked to scan, and the camera can.
  mutating func scan() {
    isUp = true
  }

  /// The camera read a code while the sheet was up.
  ///
  /// - Parameter read: What the read means.
  mutating func read(_ read: ScanRead) {
    isUp = isUp && !read.opensVisit
  }

  /// The person put the sheet away.
  mutating func cancel() {
    isUp = false
  }

  /// The scene became active, or stopped being.
  ///
  /// - Parameter active: Whether it is active now.
  mutating func scene(active: Bool) {
    sceneActive = active
  }
}
