/// What scanning a Mac's code asks of the device's camera, as a seam: whether the device can scan at all, whether Echo
/// may use the camera, asking the person for it, and whether the scanner can start now. The app passes the live one
/// (``live``), on the system's own scanner; tests pass their own.
nonisolated struct ScanCamera: Sendable {
  /// Whether the device can scan codes; false where the system's scanner doesn't run, as in the Simulator.
  var isSupported: @MainActor @Sendable () -> Bool
  /// Whether the scanner can start now: the device can scan, the person allowed the camera, and nothing restricts it.
  var isAvailable: @MainActor @Sendable () -> Bool
  /// Whether Echo may use the camera.
  var access: @MainActor @Sendable () -> CameraAccess
  /// Asks the person for the camera, as the system does once, and returns as they answer.
  var ask: @MainActor @Sendable () async -> Void
}
