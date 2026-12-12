import EchoViewer

@testable import EchoMobile

extension MobileSeams {
  /// Seams for a test: its own system, clock and dial, a clipboard that holds nothing, a device up since zero, a cool
  /// device on its own Wi-Fi unless the test scripts its signals, haptics as the test says, none unless it does,
  /// Settings opening as the test records it, a camera that can't scan unless the test gives one, version 1.0, build 7,
  /// and a path through a tunnel unless the test says not.
  ///
  /// - Parameters:
  ///   - system: What the stage asks of the system.
  ///   - clock: What waits are timed on.
  ///   - dial: How each link is reached.
  ///   - signals: What the device says of itself.
  ///   - playsHaptics: Whether the device plays haptics.
  ///   - openSettings: Opens Echo's page in the system's Settings.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached at first.
  ///   - keyboardChanges: A keyboard being attached or going, as the test says.
  ///   - camera: The camera that scans a Mac's code.
  ///   - tunnel: Whether the device's path goes through a tunnel.
  /// - Returns: The seams.
  static func test(
    system: StageSystem = .inert,
    clock: any Clock<Duration>,
    dial: @escaping ViewerSession.Dial,
    signals: DeviceSignals = .cool,
    playsHaptics: Bool = false,
    openSettings: @escaping @MainActor @Sendable () -> Void = {},
    hardwareKeyboard: Bool = true,
    keyboardChanges: AsyncStream<Bool> = AsyncStream { $0.finish() },
    camera: ScanCamera = .none,
    tunnel: Bool = true
  ) -> MobileSeams {
    MobileSeams(
      system: system,
      pasteboard: .empty,
      clock: clock,
      uptime: { .zero },
      dial: dial,
      signals: signals,
      playsHaptics: { playsHaptics },
      openSettings: openSettings,
      hardwareKeyboard: { hardwareKeyboard },
      hardwareKeyboardChanges: { keyboardChanges },
      camera: camera,
      version: ("1.0", "7"),
      tunnel: { tunnel }
    )
  }
}
