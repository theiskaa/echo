#if os(iOS)
  import CoreHaptics
  import EchoViewer
  import GameController
  import UIKit

  extension MobileSeams {
    /// The app's own: the system, the general pasteboard, the real clock, Echo's port at each Mac's address, the
    /// device's own signals, its own haptics, as its hardware tells, Echo's page in the system's Settings, the hardware
    /// keyboards GameController sees come and go, the device's camera, and the version and build in the app's bundle.
    static let live = MobileSeams(
      system: .live,
      pasteboard: .live,
      clock: ContinuousClock(),
      uptime: { .seconds(ProcessInfo.processInfo.systemUptime) },
      dial: ViewerSession.dialDirectly,
      signals: .live,
      playsHaptics: { CHHapticEngine.capabilitiesForHardware().supportsHaptics },
      openSettings: {
        if let page = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(page)
        }
      },
      hardwareKeyboard: { GCKeyboard.coalesced != nil },
      hardwareKeyboardChanges: {
        AsyncStream { continuation in
          let center = NotificationCenter.default
          // Unstructured: follows keyboards being attached for as long as the stream is read, first reading whether
          // one is, so a keyboard found before it listens isn't missed.
          let attached = Task { @MainActor in
            let connected = center.notifications(named: .GCKeyboardDidConnect)
            continuation.yield(GCKeyboard.coalesced != nil)
            for await _ in connected {
              continuation.yield(true)
            }
          }
          // Unstructured: follows keyboards going for as long as the stream is read.
          let gone = Task { @MainActor in
            for await _ in center.notifications(named: .GCKeyboardDidDisconnect) {
              continuation.yield(GCKeyboard.coalesced != nil)
            }
          }
          continuation.onTermination = { _ in
            attached.cancel()
            gone.cancel()
          }
        }
      },
      camera: .live,
      version: (
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
      )
    )
  }
#endif
