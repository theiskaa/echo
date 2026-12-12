import EchoUI

/// Whether the scan sheet is up, whether its camera runs, and whether it waits on the Mac just scanned. Nothing else
/// decides any of them: no callback of the camera's, no binding of a view's and no dismissal. The sheet goes up as the
/// person scans and stays up through a read that isn't a code to act on. At one that is, the camera stops and the
/// sheet stays, waiting, so the person keeps looking where they scanned: while the visit that read began connects or
/// waits for Allow, also before its dial has begun. It comes down as that Mac lets this device in, as the visit ends,
/// which then shows on the page, as another visit takes its place, as the person puts the sheet away, as another
/// sheet is asked for, and as its camera can't scan. The camera runs only while the person scans and the scene is
/// active, so it stops the moment a read is accepted, as the sheet closes, and as the scene deactivates or goes to the
/// background; a read counts only while the camera runs. Pure.
nonisolated struct ScanSheetRule: Equatable {
  /// A visit as the sheet follows it.
  struct Visit: Equatable {
    /// Whether it began with a scan.
    var scanned: Bool
    /// Whether its Mac let this device in.
    var letIn: Bool
    /// Whether it ended.
    var ended: Bool
  }

  // Where the sheet stands.
  private enum Standing: Equatable {
    case down
    /// Up, the camera reading.
    case scanning
    /// Up after a read that opens a visit; `dialled` once that visit has shown.
    case waiting(dialled: Bool)
  }

  private var standing = Standing.down
  // Whether the scene is active.
  private var sceneActive = false

  /// Whether the sheet is up.
  var isUp: Bool {
    standing != .down
  }

  /// Whether the sheet waits on the Mac just scanned, its camera stopped.
  var waits: Bool {
    standing != .down && standing != .scanning
  }

  /// Whether the camera runs, and so whether a read counts.
  var cameraRuns: Bool {
    standing == .scanning && sceneActive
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
    standing = .scanning
  }

  /// The camera read a code; one read while the camera doesn't run changes nothing.
  ///
  /// - Parameter read: What the read means.
  mutating func read(_ read: ScanRead) {
    if cameraRuns, read.opensVisit {
      standing = .waiting(dialled: false)
    }
  }

  /// The visit as it stands now, told as it changes: while the sheet waits, a visit a scan began that still connects
  /// or waits for Allow holds it up; one the Mac let in, one that ended, one no scan began, or none once the scan's
  /// own has shown, brings it down.
  ///
  /// - Parameter visit: The visit shown; nil with none.
  mutating func visit(_ visit: Visit?) {
    guard case .waiting(let dialled) = standing else {
      return
    }
    if let visit {
      standing = visit.scanned && !visit.letIn && !visit.ended ? .waiting(dialled: true) : .down
    } else if dialled {
      standing = .down
    }
  }

  /// The sheet comes down: the person put it away, another sheet is asked for, or its camera can't scan.
  mutating func close() {
    standing = .down
  }

  /// The scene became active, or stopped being.
  ///
  /// - Parameter active: Whether it is active now.
  mutating func scene(active: Bool) {
    sceneActive = active
  }
}
