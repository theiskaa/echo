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

  @Test("waiting on a window is answered once every picture running has left that window out")
  func answeredOnceLeftOut() async {
    let hidden = HiddenWindows()
    let first = hidden.watch {}
    let second = hidden.watch {}
    hidden.left(out: [], by: first)
    hidden.left(out: [], by: second)
    hidden.hide(42)
    async let left: Void = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.left(out: [42], by: first)
    #expect(hidden.waiting == 1)
    hidden.left(out: [42, 7], by: second)
    #expect(hidden.waiting == 0)
    await left
  }

  @Test("a picture that took a set which asked for the window but didn't find it doesn't answer the wait for it")
  func notFoundKeepsWaiting() async {
    let hidden = HiddenWindows()
    let picture = hidden.watch {}
    hidden.left(out: [], by: picture)
    hidden.hide(42)
    async let left: Void = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.left(out: [7], by: picture)
    #expect(hidden.waiting == 1)
    hidden.left(out: [7, 42], by: picture)
    #expect(hidden.waiting == 0)
    await left
  }

  @Test("waiting on a window is answered at once when no picture runs, and as the last one running stops")
  func noPicture() async {
    let hidden = HiddenWindows()
    hidden.hide(42)
    await hidden.whenLeftOut(42)
    let picture = hidden.watch {}
    await hidden.whenLeftOut(42)
    hidden.left(out: [], by: picture)
    async let stopped: Void = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.left(out: nil, by: picture)
    #expect(hidden.waiting == 0)
    await stopped
    hidden.left(out: [], by: picture)
    async let finished: Void = hidden.whenLeftOut(42)
    await eventually { hidden.waiting == 1 }
    hidden.unwatch(picture)
    #expect(hidden.waiting == 0)
    await finished
  }

  @Test("a wait whose task is cancelled ends, though the window is never left out")
  func cancelled() async {
    let hidden = HiddenWindows()
    let picture = hidden.watch {}
    hidden.left(out: [], by: picture)
    // Unstructured: the wait under test, cancelled below.
    let waiting = Task { await hidden.whenLeftOut(42) }
    await eventually { hidden.waiting == 1 }
    waiting.cancel()
    await waiting.value
    #expect(hidden.waiting == 0)
  }
}
