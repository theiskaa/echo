#if os(iOS)
  import EchoFront
  import EchoLink
  import EchoTestClock
  import EchoTestSupport
  import Testing

  @testable import EchoMobile

  @MainActor
  struct DeviceSignalsLiveTests {
    @Test(
      "battery monitoring stays on while one window follows the device as another stops, and goes off once both stop",
      .timeLimit(.minutes(1))
    )
    func overlappingReaders() async {
      // Monitoring as each reader starts or stops, in turn.
      let set = Told<Bool>()
      let signals = DeviceSignals.live(battery: BatteryWatch { set.record($0) })
      let (older, newer) = (Self.saving(signals), Self.saving(signals))
      older.follow()
      newer.follow()
      await set.until { set.all.count == 2 }
      #expect(set.all == [true, true])
      older.stop()
      await set.until { set.all.count == 3 }
      #expect(set.all.last == true)
      newer.stop()
      await set.until { set.all.count == 4 }
      #expect(set.all == [true, true, true, false])
    }

    // What one window saves, following `signals`.
    private static func saving(_ signals: DeviceSignals) -> VisitSaving {
      let clock = ManualClock()
      return VisitSaving(
        signals: signals,
        quiet: nil,
        heatAhead: 0,
        saveEnergy: { true },
        clock: clock,
        elapsed: clock.elapsed()
      )
    }
  }
#endif
