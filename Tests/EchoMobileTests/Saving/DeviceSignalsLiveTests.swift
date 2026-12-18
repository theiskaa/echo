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
      let turned = Told<Bool>()
      let signals = DeviceSignals.live(battery: BatteryWatch { turned.record($0) })
      let (older, newer) = (Self.saving(signals), Self.saving(signals))
      older.follow()
      newer.follow()
      await turned.until { !turned.all.isEmpty }
      older.stop()
      await MainActor.turn()
      #expect(turned.all == [true])
      newer.stop()
      await turned.until { turned.last == false }
      #expect(turned.all == [true, false])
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
