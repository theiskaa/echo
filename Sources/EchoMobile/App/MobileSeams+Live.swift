#if os(iOS)
  import CoreHaptics
  import EchoViewer
  import Foundation

  extension MobileSeams {
    /// The app's own: the system, the general pasteboard, the real clock, Echo's port at each Mac's address, and the
    /// device's own haptics, as its hardware tells.
    static let live = MobileSeams(
      system: .live,
      pasteboard: .live,
      clock: ContinuousClock(),
      uptime: { .seconds(ProcessInfo.processInfo.systemUptime) },
      dial: ViewerSession.dialDirectly,
      playsHaptics: { CHHapticEngine.capabilitiesForHardware().supportsHaptics }
    )
  }
#endif
