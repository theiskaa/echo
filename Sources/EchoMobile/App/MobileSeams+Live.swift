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
      hardwareKeyboardChanges: { KeyboardWatch.changes(in: .default) { GCKeyboard.coalesced != nil } },
      camera: .live,
      version: (
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
      )
    )
  }
#endif
