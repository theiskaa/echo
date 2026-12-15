import EchoFront

extension DeviceSignals {
  /// A cool Mac on an unmetered network, which says so once: nothing of this Mac's own is followed.
  static let cool = DeviceSignals {
    AsyncStream { readings in
      var facts = SavingFacts()
      facts.onPower = nil
      readings.yield(facts)
      readings.finish()
    }
  }
}
