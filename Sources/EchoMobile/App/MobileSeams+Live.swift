#if os(iOS)
  import CoreHaptics
  import EchoViewer
  import GameController
  import Network
  import UIKit

  extension MobileSeams {
    /// The app's own: the system, the general pasteboard, the app's own folders for brought files, the real clock,
    /// the device's own date and time, Echo's port at each Mac's address, the device's own signals, its own haptics,
    /// as its hardware tells, played by UIKit, Echo's page in the system's Settings, the hardware keyboards
    /// GameController sees come and go, the device's camera, the version and build in the app's bundle, the path's
    /// interfaces as Network first gives them, where a tunnel shows as one of type `other`, and the device's speaker.
    ///
    /// - Parameter speakers: The audio session the app's speakers share, made once for the app's life.
    /// - Returns: The seams.
    static func live(speakers: SpeakerSession) -> MobileSeams {
      MobileSeams(
        system: .live,
        pasteboard: .live,
        arrivals: .live,
        copies: copies(),
        clock: ContinuousClock(),
        uptime: { .seconds(ProcessInfo.processInfo.systemUptime) },
        now: { .now },
        dial: ViewerSession.dialDirectly,
        signals: .live,
        playsHaptics: { CHHapticEngine.capabilitiesForHardware().supportsHaptics },
        haptics: .live,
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
        ),
        tunnel: {
          for await path in NWPathMonitor() {
            return path.availableInterfaces.contains { $0.type == .other }
          }
          return false
        },
        soundOutput: .live(sharing: speakers)
      )
    }

    // Echo's own folder for what other apps hand it, in the app's temporary folder, one for each launch: what an
    // earlier launch left there goes, as nothing of it is sent any more.
    private static func copies() -> URL {
      let base = URL.temporaryDirectory.appending(path: "Handed", directoryHint: .isDirectory)
      let launch = String(ProcessInfo.processInfo.processIdentifier)
      let left = (try? FileManager.default.contentsOfDirectory(atPath: base.path(percentEncoded: false))) ?? []
      for name in left where name != launch {
        try? FileManager.default.removeItem(at: base.appending(path: name))
      }
      return base.appending(path: launch, directoryHint: .isDirectory)
    }
  }
#endif
