#if os(iOS)
  import CoreHaptics
  import EchoViewer
  import UIKit

  extension MobileSeams {
    /// The app's own: the system, the general pasteboard, the real clock, Echo's port at each Mac's address, the
    /// device's own haptics, as its hardware tells, and Echo's page in the system's Settings.
    static let live = MobileSeams(
      system: .live,
      pasteboard: .live,
      clock: ContinuousClock(),
      uptime: { .seconds(ProcessInfo.processInfo.systemUptime) },
      dial: ViewerSession.dialDirectly,
      playsHaptics: { CHHapticEngine.capabilitiesForHardware().supportsHaptics },
      openSettings: {
        if let page = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(page)
        }
      }
    )
  }
#endif
