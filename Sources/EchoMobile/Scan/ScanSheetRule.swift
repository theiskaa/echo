import EchoUI

/// Whether the scan sheet is up, and whether its camera runs. Nothing else decides either: no callback of the camera's,
/// no binding of a view's and no dismissal. The sheet goes up as the person scans, stays up through a read that isn't
/// a code to act on, and comes down at one that is, as the person puts it away, as another sheet is asked for, and as
/// its camera can't scan. The camera runs only while the sheet is up and the scene is active, so it stops the moment
/// a read is accepted, as the sheet closes, and as the scene deactivates or goes to the background; a read counts
/// only while the camera runs. Pure.
nonisolated struct ScanSheetRule: Equatable {
  /// Whether the sheet is up.
  private(set) var isUp = false
  // Whether the scene is active.
  private var sceneActive = false

  /// Whether the camera runs, and so whether a read counts.
  var cameraRuns: Bool {
    isUp && sceneActive
  }

  /// Whether what the person asks for opens a sheet of its own, Settings or Help's gestures, so the scan sheet
  /// closes first: the window shows one sheet at a time.
  ///
  /// - Parameter event: What the person did.
  /// - Returns: Whether the scan sheet gives way to it.
  static func givesWay(to event: MobileEvent) -> Bool {
    switch event {
    case .openSettings, .showGestures, .customizeKeys, .keys(.lift(.customize)), .keys(.activate(.customize)):
      true
    default:
      false
    }
  }

  /// The person asked to scan, and the camera can.
  mutating func scan() {
    isUp = true
  }

  /// The camera read a code; one read while the camera doesn't run changes nothing.
  ///
  /// - Parameter read: What the read means.
  mutating func read(_ read: ScanRead) {
    isUp = isUp && !(cameraRuns && read.opensVisit)
  }

  /// The sheet comes down with nothing read: the person put it away, another sheet is asked for, or its camera can't
  /// scan.
  mutating func close() {
    isUp = false
  }

  /// The scene became active, or stopped being.
  ///
  /// - Parameter active: Whether it is active now.
  mutating func scene(active: Bool) {
    sceneActive = active
  }
}
