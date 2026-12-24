import EchoUI

/// Whether the sheet for adding a Mac is up, whether its camera runs, and whether it waits on the Mac just scanned.
/// Nothing else decides any of them: no callback of the camera's, no binding of a view's and no dismissal. The sheet
/// goes up as the person adds a Mac, scanning where the camera can and without the camera where it can't or where they
/// asked for another way than scanning, and stays up through a read that isn't a code to act on. At one that is, the
/// camera stops and the sheet stays, waiting, so the person keeps looking where they scanned: while the visit that read
/// began connects or waits for Allow, also before its dial has begun. It comes down as that Mac lets this device in, as
/// the visit ends, which then shows on the page, as another visit takes its place, as the person puts the sheet away,
/// as another sheet is asked for, and as its camera can't scan. The camera runs only while the person scans and the
/// scene is active, so it stops the moment a read is accepted, as the sheet closes, and as the scene deactivates or
/// goes to the background; a read counts only while the camera runs. Pure.
nonisolated struct ScanSheetRule: Equatable {
  // Where the sheet stands.
  private enum Standing: Equatable {
    case down
    /// Up, the camera reading.
    case scanning
    /// Up with no camera, which can't scan: the other ways to add a Mac alone.
    case adding
    /// Up with no camera, whether or not it can scan: the person asked for another way.
    case otherWays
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
    guard case .waiting = standing else {
      return false
    }
    return true
  }

  /// Whether the sheet shows the camera: while it scans.
  var showsCamera: Bool {
    standing == .scanning
  }

  /// Whether the camera runs, and so whether a read counts.
  var cameraRuns: Bool {
    standing == .scanning && sceneActive
  }

  /// Whether what the person asks for opens a sheet of its own, Settings or Help's gestures, so the scan sheet and
  /// Help's gestures close first: the window shows one sheet at a time.
  ///
  /// - Parameter event: What the person did.
  /// - Returns: Whether the sheet that is up gives way to it.
  static func givesWay(to event: MobileEvent) -> Bool {
    switch event {
    case .openSettings, .deviceName, .showGestures, .customizeKeys, .keys(.lift(.customize)),
      .keys(.activate(.customize)):
      true
    default:
      false
    }
  }

  /// The person asked to add a Mac: the sheet goes up, scanning where the camera can.
  ///
  /// - Parameter camera: Whether the camera can scan.
  mutating func open(camera: Bool) {
    standing = camera ? .scanning : .adding
  }

  /// The person asked for another way to add a Mac than to scan its code: the sheet goes up with no camera.
  mutating func openOtherWays() {
    standing = .otherWays
  }

  /// Whether the camera can scan now, as it failed or as the scene came back: the sheet, while the person adds a Mac,
  /// shows the camera or goes on without it. Nothing while it is down, waits, or shows another way they asked for.
  ///
  /// - Parameter can: Whether the camera can scan.
  mutating func camera(_ can: Bool) {
    if standing == .scanning || standing == .adding {
      standing = can ? .scanning : .adding
    }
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
  mutating func visit(_ visit: ScanVisit?) {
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
