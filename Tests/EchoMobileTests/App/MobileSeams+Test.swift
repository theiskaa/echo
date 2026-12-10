import EchoViewer

@testable import EchoMobile

extension MobileSeams {
  /// Seams for a test: its own system, clock and dial, a clipboard that holds nothing, a device up since zero, and
  /// haptics as the test says, none unless it does.
  ///
  /// - Parameters:
  ///   - system: What the stage asks of the system.
  ///   - clock: What waits are timed on.
  ///   - dial: How each link is reached.
  ///   - playsHaptics: Whether the device plays haptics.
  /// - Returns: The seams.
  static func test(
    system: StageSystem = .inert,
    clock: any Clock<Duration>,
    dial: @escaping ViewerSession.Dial,
    playsHaptics: Bool = false
  ) -> MobileSeams {
    MobileSeams(
      system: system,
      pasteboard: .empty,
      clock: clock,
      uptime: { .zero },
      dial: dial,
      playsHaptics: { playsHaptics }
    )
  }
}
