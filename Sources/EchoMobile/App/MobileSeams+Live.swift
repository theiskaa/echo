#if os(iOS)
  import CoreHaptics
  import EchoViewer
  import GameController
  import Network
  import SwiftUI
  import UIKit

  extension MobileSeams {
    /// The app's own: the system, the general pasteboard, the app's own folders for brought files, the real clock, the
    /// device's own date and time, Echo's port at each Mac's address, the device's own signals, its own haptics, as its
    /// hardware tells, played by UIKit, Echo's page in the system's Settings, TestFlight, the hardware keyboards
    /// GameController sees come and go, the device's camera, the version the app read, the path's interfaces as Network
    /// first gives them, where a tunnel shows as one of type `other`, the device's speaker, and the person's words
    /// heard on the device.
    ///
    /// - Parameters:
    ///   - speakers: The audio session the app's speakers and its microphone share, made once for the app's life.
    ///   - time: The time iOS gives the app in the background, which the system holds and the clipboard reads, made
    ///     once for the app's life.
    ///   - battery: The device's battery monitoring, which the signals hold, made once for the app's life.
    ///   - version: The app's version, as its configuration read it.
    /// - Returns: The seams.
    static func live(
      speakers: SpeakerSession,
      time: BackgroundTime,
      battery: BatteryWatch,
      version: String
    ) -> MobileSeams {
      MobileSeams(
        system: .live(time: time),
        pasteboard: .live(time: time),
        arrivals: .live,
        copies: LaunchFolder.swept(),
        clock: ContinuousClock(),
        uptime: { .seconds(ProcessInfo.processInfo.systemUptime) },
        now: { .now },
        dial: ViewerSession.dialDirectly,
        signals: .live(battery: battery),
        playsHaptics: CHHapticEngine.capabilitiesForHardware().supportsHaptics,
        haptics: .live,
        announce: { words in
          AccessibilityNotification.Announcement(words)
            .post()
        },
        openSettings: {
          if let page = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(page)
          }
        },
        openUpdates: {
          // TestFlight itself, or its page, which offers it, where it isn't on the device. Until Echo is on the App
          // Store, which it then opens instead.
          guard let app = URL(string: "itms-beta://"), let page = URL(string: "https://testflight.apple.com") else {
            return
          }
          UIApplication.shared.open(app) { opened in
            if !opened {
              UIApplication.shared.open(page)
            }
          }
        },
        hardwareKeyboard: { GCKeyboard.coalesced != nil },
        hardwareKeyboardChanges: { KeyboardWatch.changes(in: .default) { GCKeyboard.coalesced != nil } },
        camera: .live,
        listening: .live(sharing: speakers),
        version: version,
        tunnel: {
          for await path in NWPathMonitor() {
            return path.availableInterfaces.contains { $0.type == .other }
          }
          return false
        },
        soundOutput: .live(sharing: speakers)
      )
    }
  }
#endif
