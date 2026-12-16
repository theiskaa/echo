import EchoFront

extension DeviceSignals {
  /// A cool device on battery and its own Wi-Fi, which says so once.
  package static let cool = DeviceSignals {
    AsyncStream { readings in
      readings.yield(SavingFacts())
      readings.finish()
    }
  }

  /// A cool Mac on an unmetered network, which says so once: nothing of the Mac's own is followed, and its battery
  /// isn't read.
  package static let coolMac = DeviceSignals {
    AsyncStream { readings in
      var facts = SavingFacts()
      facts.onPower = nil
      readings.yield(facts)
      readings.finish()
    }
  }
}
