import EchoFront
import EchoViewer
import Foundation

@testable import EchoMobile

extension MobileSeams {
  /// The date and time a test's seams say it is, unless the test says another.
  static let testDate = Date(timeIntervalSinceReferenceDate: 786_000_000)

  /// Seams for a test: its own system, clock and dial, a clipboard that holds nothing, nowhere for brought files, a
  /// device up since zero, whose date and time stay at ``testDate`` unless the test moves them, a cool device on its
  /// own Wi-Fi unless the test scripts its signals, haptics as the test says, none unless it does, played where the
  /// test hears them, Settings opening as the test records it, a camera that can't scan unless the test gives one,
  /// version 1.0, a path through a tunnel, which only the app's own search asks: a test gives its search a
  /// tunnel of its own, and no speaker.
  ///
  /// - Parameters:
  ///   - system: What the stage asks of the system.
  ///   - clock: What waits are timed on.
  ///   - now: The date and time now, as the test says.
  ///   - dial: How each link is reached.
  ///   - signals: What the device says of itself.
  ///   - playsHaptics: Whether the device plays haptics.
  ///   - haptics: What plays them.
  ///   - announce: Has VoiceOver say something.
  ///   - openSettings: Opens Echo's page in the system's Settings.
  ///   - openUpdates: Opens the app Echo is updated in.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached at first.
  ///   - keyboardChanges: A keyboard being attached or going, as the test says.
  ///   - camera: The camera that scans a Mac's code.
  ///   - listening: How the person is heard; never unless the test makes it up.
  ///   - pasteboard: What was copied on this device; nothing unless the test copies something.
  ///   - arrivals: Where brought files go; nowhere unless the test gives a folder of its own.
  ///   - copies: Where what other apps hand Echo is copied: a new temporary folder nothing makes unless a test drops
  ///     or pastes files, which then gives one of its own and removes it.
  /// - Returns: The seams.
  static func test(
    system: StageSystem = .inert,
    clock: any Clock<Duration>,
    now: @escaping @MainActor @Sendable () -> Date = { MobileSeams.testDate },
    dial: @escaping ViewerSession.Dial,
    signals: DeviceSignals = .cool,
    playsHaptics: Bool = false,
    haptics: HapticPlayer = .none,
    announce: @escaping @MainActor @Sendable (String) -> Void = { _ in },
    openSettings: @escaping @MainActor @Sendable () -> Void = {},
    openUpdates: @escaping @MainActor @Sendable () -> Void = {},
    hardwareKeyboard: Bool = true,
    keyboardChanges: AsyncStream<Bool> = AsyncStream { $0.finish() },
    camera: ScanCamera = .none,
    listening: Listening = .none,
    pasteboard: Pasteboard = .empty,
    arrivals: MobileArrivals = .refusing,
    copies: URL = .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
  ) -> MobileSeams {
    MobileSeams(
      system: system,
      pasteboard: pasteboard,
      arrivals: arrivals,
      copies: copies,
      clock: clock,
      uptime: { .zero },
      now: now,
      dial: dial,
      signals: signals,
      playsHaptics: playsHaptics,
      haptics: haptics,
      announce: announce,
      openSettings: openSettings,
      openUpdates: openUpdates,
      hardwareKeyboard: { hardwareKeyboard },
      hardwareKeyboardChanges: { keyboardChanges },
      camera: camera,
      listening: listening,
      version: "1.0",
      tunnel: { true },
      soundOutput: .none
    )
  }
}
