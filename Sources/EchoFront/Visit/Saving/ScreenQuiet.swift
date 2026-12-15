/// How long a still picture keeps this device's screen lit, as its front end gives it: as usual, and while Low Power
/// Mode is on, which ``SavingRule`` takes the shorter of where the person lets Echo save.
package struct ScreenQuiet: Equatable, Sendable {
  /// How long the screen stays lit for a picture after its last frame came.
  package var usual: Duration
  /// How long it stays lit for a still picture while Low Power Mode is on, never longer than ``usual``.
  package var lowPower: Duration

  /// Creates the times.
  ///
  /// - Parameters:
  ///   - usual: How long the screen stays lit for a still picture.
  ///   - lowPower: How long it stays lit while Low Power Mode is on.
  package init(usual: Duration, lowPower: Duration) {
    self.usual = usual
    self.lowPower = lowPower
  }

  /// Whether the screen sleeps sooner for a still picture while Low Power Mode is on, which Settings says only then.
  package var sleepsSoonerInLowPowerMode: Bool {
    lowPower < usual
  }
}
