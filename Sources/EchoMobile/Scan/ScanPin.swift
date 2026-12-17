#if DEBUG
  import Foundation

  /// A debug build launched to scan with no camera, or to hold a read: `-scan <text>` opens the scan sheet as the
  /// window first shows, over a stand-in for the camera, and reads `<text>` as a code's, so everything after a read
  /// can be run and pictured in the Simulator, where the system's scanner doesn't run; `-holdScan <seconds>` holds a
  /// read that long before its dial, so a code can run out with one camera. Read from the launch's arguments
  /// (``MobileConfiguration``).
  struct ScanPin {
    /// The text the stand-in reads; nil for the device's own camera.
    let text: String?
    /// How long a read waits before its dial.
    let hold: Duration

    /// The pin a launch's arguments ask for.
    ///
    /// - Parameter arguments: The launch's arguments, by name; nil when they ask for no scan and no hold.
    init?(arguments: [String: Any]) {
      let text = arguments["scan"] as? String
      let hold = (arguments["holdScan"] as? String)
        .flatMap(Double.init)
      guard text != nil || hold != nil else {
        return nil
      }
      self.text = text
      self.hold = .seconds(hold ?? 0)
    }

    /// A camera that needs none: the device can scan, and the person allowed it.
    static let camera = ScanCamera(isSupported: { true }, isAvailable: { true }, access: { .allowed }, ask: {})
  }
#endif
