/// What the device says of itself while a visit is under way: its heat, Low Power Mode, whether it is on power, and
/// whether its network is metered or in Low Data Mode. A seam: each front end gives the device's own, and tests a
/// script.
package struct DeviceSignals: Sendable {
  /// Starts following the device: the stream gives the reading as it is now, once its network is known, then each
  /// change. Everything started stops as the stream ends, so nothing watches the device while nobody reads it.
  package var follow: @MainActor @Sendable () -> AsyncStream<SavingFacts>

  /// Creates the seam.
  ///
  /// - Parameter follow: Starts following the device.
  package init(follow: @escaping @MainActor @Sendable () -> AsyncStream<SavingFacts>) {
    self.follow = follow
  }
}
