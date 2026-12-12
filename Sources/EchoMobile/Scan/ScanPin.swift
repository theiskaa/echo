#if DEBUG
  import Foundation

  /// A debug build launched to scan with no camera, or to hold a read: `-scan <text>` opens the scan sheet as the
  /// window first shows, over a stand-in for the camera, and reads `<text>` as a code's, so everything after a read
  /// can be run and pictured in the Simulator, where the system's scanner doesn't run; `-holdScan <seconds>` holds a
  /// read that long before its dial, so a code can run out with one camera. Read once from the launch's arguments
  /// alone, so nothing kept in the defaults can scan.
  struct ScanPin {
    /// The text the stand-in reads; nil for the device's own camera.
    let text: String?
    /// How long a read waits before its dial.
    let hold: Duration

    /// The launch's pin, if it asked for one.
    static let current: ScanPin? = {
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
      let text = arguments["scan"] as? String
      let hold = (arguments["holdScan"] as? String)
        .flatMap(Double.init)
      guard text != nil || hold != nil else {
        return nil
      }
      return ScanPin(text: text, hold: .seconds(hold ?? 0))
    }()

    /// A camera that needs none: the device can scan, and the person allowed it.
    static let camera = ScanCamera(isSupported: { true }, isAvailable: { true }, access: { .allowed }, ask: {})
  }
#endif
