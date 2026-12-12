import Testing

@testable import EchoUI

struct WaitTests {
  // Lets the task started run until it sleeps on the clock. It counts turns, not time.
  private func asleep(on clock: ManualClock) async {
    for _ in 0..<100_000 where clock.sleeping == 0 {
      await Task.yield()
    }
    #expect(clock.sleeping == 1)
  }

  @Test("a key counts as held once a finger has stayed on it a hold's length, and not a moment before")
  func keyHold() async {
    let clock = ManualClock()
    let hold = Wait.keyHold(on: clock)
    let held = Task { await hold.lasts() }
    await asleep(on: clock)
    clock.advance(by: KeyRowLayout.hold - .milliseconds(1))
    #expect(clock.sleeping == 1)
    clock.advance(by: .milliseconds(1))
    #expect(await held.value)
  }

  @Test("a finger that lets go first never counts as a hold, however long it is waited after")
  func letGo() async {
    let clock = ManualClock()
    let hold = Wait.keyHold(on: clock)
    let held = Task { await hold.lasts() }
    await asleep(on: clock)
    held.cancel()
    #expect(await held.value == false)
    clock.advance(by: KeyRowLayout.hold)
    #expect(clock.sleeping == 0)
  }

  @Test("a wait lasts its own length on the clock it is given")
  func ownLength() async {
    let clock = ManualClock()
    let wait = Wait(.seconds(3), on: clock)
    let lasted = Task { await wait.lasts() }
    await asleep(on: clock)
    clock.advance(by: .seconds(2))
    #expect(clock.sleeping == 1)
    clock.advance(by: .seconds(1))
    #expect(await lasted.value)
  }
}
