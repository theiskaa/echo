/// What the device says of itself while a visit is under way: its heat, Low Power Mode, whether it is on power, and
/// whether its network is metered or in Low Data Mode. A seam: the device's own on iOS, and a script in tests.
nonisolated struct DeviceSignals: Sendable {
  /// Starts following the device: the stream gives the reading as it is now, once its network is known, then each
  /// change. Everything started stops as the stream ends, so nothing watches the device while nobody reads it.
  var follow: @MainActor @Sendable () -> AsyncStream<SavingFacts>
}
