import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoHost

struct HiddenWindowsTests {
  @Test(
    "a window showing another Mac is left out while open, and a watcher hears each real change, until it stops watching"
  )
  func changes() {
    let hidden = HiddenWindows()
    let heard = Mutex(0)
    let token = hidden.watch { heard.withLock { $0 += 1 } }
    hidden.hide(42)
    hidden.hide(42)
    #expect(hidden.numbers == [42])
    hidden.unhide(42)
    #expect(hidden.numbers.isEmpty)
    hidden.unwatch(token)
    hidden.hide(7)
    #expect(heard.withLock { $0 } == 2)
  }

  @Test("waiting on a window is answered yes once every picture running has left that window out")
  func answeredOnceLeftOut() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    let first = hidden.watch {}
    let second = hidden.watch {}
    hidden.left(out: [], by: first)
    hidden.left(out: [], by: second)
    hidden.hide(42)
    async let left = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.left(out: [42], by: first)
    #expect(hidden.waiting == 1)
    hidden.left(out: [42, 7], by: second)
    #expect(hidden.waiting == 0)
    #expect(await left)
  }

  @Test("a window let back and hidden again is waited on until a filter taken after leaves it out, not the old one")
  func hiddenAgainWaitsForANewFilter() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    let picture = hidden.watch {}
    hidden.hide(42)
    _ = hidden.numbers(readBy: picture)
    hidden.left(out: [42], by: picture)
    hidden.unhide(42)
    hidden.hide(42)
    async let left = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    // The filter that let it back lands first, then the one that leaves it out again.
    _ = hidden.numbers(readBy: picture)
    hidden.left(out: [], by: picture)
    #expect(hidden.waiting == 1)
    hidden.left(out: [42], by: picture)
    #expect(await left)
  }

  @Test("a filter read before a window was let back and hidden again, landing after, doesn't answer the wait for it")
  func staleFilterAfterHiddenAgain() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    let picture = hidden.watch {}
    hidden.left(out: [], by: picture)
    hidden.hide(42)
    _ = hidden.numbers(readBy: picture)
    hidden.unhide(42)
    hidden.hide(42)
    async let left = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    // The filter read before the window was let back lands now: it may be replaced by the one that lets it back.
    hidden.left(out: [42], by: picture)
    #expect(hidden.waiting == 1)
    _ = hidden.numbers(readBy: picture)
    hidden.left(out: [42], by: picture)
    #expect(await left)
  }

  @Test("a picture that took a set which asked for the window but didn't find it doesn't answer the wait for it")
  func notFoundKeepsWaiting() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    let picture = hidden.watch {}
    hidden.left(out: [], by: picture)
    hidden.hide(42)
    async let left = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.left(out: [7], by: picture)
    #expect(hidden.waiting == 1)
    hidden.left(out: [7, 42], by: picture)
    #expect(await left)
  }

  @Test("waiting on a window is answered yes at once when no picture runs, and as the last one running stops")
  func noPicture() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    hidden.hide(42)
    #expect(await hidden.whenLeftOut(42))
    let picture = hidden.watch {}
    #expect(await hidden.whenLeftOut(42))
    hidden.left(out: [], by: picture)
    async let stopped = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.left(out: nil, by: picture)
    #expect(await stopped)
    hidden.left(out: [], by: picture)
    async let finished = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.unwatch(picture)
    #expect(await finished)
  }

  @Test("a window waited on is required of every stream until it is let back, so one that didn't find it may not run")
  func required() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    hidden.hide(42)
    hidden.hide(7)
    #expect(hidden.allows([]))
    #expect(await hidden.whenLeftOut(42))
    #expect(!hidden.allows([]))
    #expect(!hidden.allows([7]))
    #expect(hidden.allows([7, 42]))
    hidden.unhide(42)
    #expect(hidden.allows([7]))
  }

  @Test("waiting on a window tells a picture that hasn't left it out to take its filter again, and no other")
  func tellsThoseBehind() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    let told = Recorder<String>()
    let behind = hidden.watch { told.record("behind") }
    let ahead = hidden.watch { told.record("ahead") }
    hidden.hide(42)
    hidden.left(out: [], by: behind)
    hidden.left(out: [42], by: ahead)
    let heard = told.all.count
    async let left = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    #expect(told.all.dropFirst(heard) == ["behind"])
    hidden.left(out: [42], by: behind)
    #expect(await left)
  }

  @Test("a wait is answered no when its task is cancelled, the window is let back, or it was never left out")
  func answeredNo() async {
    let hidden = HiddenWindows(pause: ManualClock.never)
    let picture = hidden.watch {}
    hidden.left(out: [], by: picture)
    #expect(await hidden.whenLeftOut(42) == false)
    hidden.hide(42)
    // Unstructured: the wait under test, cancelled below.
    let cancelled = Task { await hidden.whenLeftOut(42) }
    await eventually { hidden.waiting == 1 }
    cancelled.cancel()
    #expect(await cancelled.value == false)
    async let letBack = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.unhide(42)
    #expect(await letBack == false)
    #expect(hidden.waiting == 0)
  }

  @Test("a wait that a capture never answers ends with no once its time is up, by the clock it is given")
  func bounded() async {
    let clock = ManualClock()
    let hidden = HiddenWindows(pause: { try await clock.sleep(for: $0) })
    let picture = hidden.watch {}
    hidden.left(out: [], by: picture)
    hidden.hide(42)
    async let left = hidden.whenLeftOut(42)
    await eventually { clock.sleeping == 1 && hidden.waiting == 1 }
    clock.advance(by: HiddenWindows.longestWait)
    #expect(await left == false)
    #expect(!hidden.allows([]))
  }
}
