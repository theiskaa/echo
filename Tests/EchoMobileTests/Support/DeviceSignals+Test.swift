import EchoFront

extension DeviceSignals {
  /// A cool device on battery and its own Wi-Fi, which says so once.
  static let cool = DeviceSignals {
    AsyncStream { readings in
      readings.yield(SavingFacts())
      readings.finish()
    }
  }
}
