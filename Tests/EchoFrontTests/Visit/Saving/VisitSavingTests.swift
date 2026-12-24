import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoFront

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitSavingTests {
  @Test("a visit left just as the device says it is hot carries on at full pace on a device cool by then")
  func leftAsItHeats() async {
    let clock = ManualClock()
    let device = Told<AsyncStream<SavingFacts>.Continuation>()
    let saving = VisitSaving(
      signals: DeviceSignals {
        let (readings, tell) = AsyncStream<SavingFacts>.makeStream()
        device.record(tell)
        return readings
      },
      quiet: nil,
      heatAhead: 0,
      saveEnergy: { true },
      clock: clock,
      elapsed: clock.elapsed()
    )
    var reading = SavingFacts()
    reading.lowPowerMode = true
    saving.follow()
    device.last?.yield(reading)
    await untilObserved { saving.shown.reason == .lowPowerMode }
    reading.heat = .hot
    device.last?.yield(reading)
    saving.stop()
    clock.advance(by: .seconds(100))
    saving.follow()
    device.last?.yield(SavingFacts())
    await untilObserved { saving.shown.reason != .lowPowerMode }
    #expect(saving.shown.cap == .sixty)
  }
}
