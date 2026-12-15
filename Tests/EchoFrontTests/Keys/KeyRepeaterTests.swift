import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct KeyRepeaterTests {
  @Test("a key held while the shared Mac's repeat was off repeats on the clock once it is turned on")
  func offThenOnRepeats() async throws {
    let clock = ManualClock()
    let repeater = KeyRepeater(clock: clock)
    let sent = Recorder<Key>()
    repeater.send = { sent.record($0) }
    repeater.pace = .off
    let down = try #require(Key(code: 0, down: true, modifiers: []))
    repeater.note(down)
    repeater.pace = .standard
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all == [down] }
  }

  @Test("a key coming up that never went, as the control shortcut's, stops its repeats on the clock")
  func liftedStops() async throws {
    let clock = ManualClock()
    let repeater = KeyRepeater(clock: clock)
    let sent = Recorder<Key>()
    repeater.send = { sent.record($0) }
    repeater.note(try #require(Key(code: 53, down: true, modifiers: [])))
    await eventually { clock.sleeping == 1 }
    repeater.lifted(53)
    await eventually { clock.sleeping == 0 }
    clock.advance(by: .seconds(1))
    #expect(sent.all.isEmpty)
  }
}
