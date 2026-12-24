import EchoTestClock
import Testing

@testable import EchoUI

struct WaitTests {
  @Test("a key counts as held once a finger has stayed on it a hold's length, and not a moment before")
  func keyHold() async {
    let clock = ManualClock()
    let hold = Wait.keyHold(on: clock)
    // Owned by the test, which awaits its value.
    let held = Task { await hold.lasts() }
    await clock.untilSleeping()
    clock.advance(by: KeyRowLayout.hold - .milliseconds(1))
    #expect(clock.sleeping == 1)
    clock.advance(by: .milliseconds(1))
    #expect(await held.value)
  }

  @Test("a finger that lets go first never counts as a hold, however long it is waited after")
  func letGo() async {
    let clock = ManualClock()
    let hold = Wait.keyHold(on: clock)
    // Owned by the test, which cancels it as a finger letting go would.
    let held = Task { await hold.lasts() }
    await clock.untilSleeping()
    held.cancel()
    #expect(await held.value == false)
    clock.advance(by: KeyRowLayout.hold)
    #expect(clock.sleeping == 0)
  }

  @Test("a finger that lets go just as the hold's length is up doesn't count as a hold")
  @MainActor func letGoAsItEnds() async {
    let clock = ManualClock()
    let hold = Wait.keyHold(on: clock)
    // Owned by the test, which cancels it as a finger letting go would, before the wait can go on.
    let held = Task { await hold.lasts() }
    await clock.untilSleeping()
    clock.advance(by: KeyRowLayout.hold)
    held.cancel()
    #expect(await held.value == false)
  }

  @Test("a wait lasts its own length on the clock it is given")
  func ownLength() async {
    let clock = ManualClock()
    let wait = Wait(.seconds(3), on: clock)
    // Owned by the test, which awaits its value.
    let lasted = Task { await wait.lasts() }
    await clock.untilSleeping()
    clock.advance(by: .seconds(2))
    #expect(clock.sleeping == 1)
    clock.advance(by: .seconds(1))
    #expect(await lasted.value)
  }
}
