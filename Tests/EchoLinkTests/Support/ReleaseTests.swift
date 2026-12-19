import EchoTestSupport
import Synchronization
import Testing

struct ReleaseTests {
  // More turns than a bounded wait for a condition ever takes.
  private static let turns = 100_001

  @Test("a task held stays held however many turns everything else takes, and goes the moment the release opens")
  func heldBeyondTurns() async {
    let release = Release()
    let done = Mutex(false)
    let held = Task {
      await release.wait()
      done.withLock { $0 = true }
    }
    for _ in 0..<Self.turns {
      await Task.yield()
    }
    #expect(!done.withLock { $0 })
    release.open()
    await held.value
    #expect(done.withLock { $0 })
  }

  @Test("every task held goes as the release opens, and one that comes later passes at once")
  func everyHeld() async {
    let release = Release()
    let first = Task { await release.wait() }
    let second = Task { await release.wait() }
    release.open()
    await first.value
    await second.value
    await release.wait()
  }

  @Test("a task held by a release never opened fails the test where it waited once it is cancelled")
  func neverOpened() async {
    let release = Release()
    await withKnownIssue {
      let held = Task { await release.wait() }
      held.cancel()
      await held.value
    }
  }
}
