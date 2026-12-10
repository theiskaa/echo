#if os(iOS)
  import EchoViewer
  import Foundation

  extension MobileSeams {
    /// The app's own: the system, the general pasteboard, the real clock, and Echo's port at each Mac's address.
    static let live = MobileSeams(
      system: .live,
      pasteboard: .live,
      clock: ContinuousClock(),
      uptime: { .seconds(ProcessInfo.processInfo.systemUptime) },
      dial: ViewerSession.dialDirectly
    )
  }
#endif
