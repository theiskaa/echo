import EchoTestClock
import Testing

@testable import EchoUI

struct ScanSheetTimingTests {
  @Test("the height the sheet left goes once a whole move has passed, and not a moment before")
  func leftHeight() async {
    let clock = ManualClock()
    let timing = ScanSheetTiming(on: clock)
    // Owned by the test, which awaits its value.
    let lets = Task { await timing.letsGoOfLeftHeight() }
    await clock.untilSleeping()
    clock.advance(by: .seconds(Motion.slideDuration) - .milliseconds(1))
    #expect(clock.sleeping == 1)
    clock.advance(by: .milliseconds(1))
    #expect(await lets.value)
  }

  @Test("a move replaced by another, or a sheet that goes, keeps the height it left until the newer move is over")
  func leftHeightReplaced() async {
    let clock = ManualClock()
    let timing = ScanSheetTiming(on: clock)
    // Owned by the test, which cancels it as a newer height or the sheet's going would.
    let replaced = Task { await timing.letsGoOfLeftHeight() }
    await clock.untilSleeping()
    replaced.cancel()
    #expect(await replaced.value == false)
    clock.advance(by: .seconds(Motion.slideDuration))
    #expect(clock.sleeping == 0)
  }

  @Test("the field for a Mac's name is told of an ask once the sheet has moved to fit it")
  func nameAsked() async {
    let clock = ManualClock()
    let timing = ScanSheetTiming(on: clock)
    // Owned by the test, which awaits its value.
    let told = Task { await timing.nameAsks(2, typesName: true) }
    await clock.untilSleeping()
    clock.advance(by: .seconds(Motion.slideDuration) - .milliseconds(1))
    #expect(clock.sleeping == 1)
    clock.advance(by: .milliseconds(1))
    #expect(await told.value == 2)
  }

  @Test("an ask is told nothing while the field doesn't show, or when another ask or the sheet's going cuts it short")
  func nameNotAsked() async {
    let clock = ManualClock()
    let timing = ScanSheetTiming(on: clock)
    #expect(await timing.nameAsks(1, typesName: false) == nil)
    #expect(clock.sleeping == 0)
    // Owned by the test, which cancels it as a newer ask or the sheet's going would.
    let cut = Task { await timing.nameAsks(1, typesName: true) }
    await clock.untilSleeping()
    cut.cancel()
    #expect(await cut.value == nil)
  }
}
