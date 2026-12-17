import EchoHost
import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoApp

@MainActor
struct SharingLifetimeTests {
  @Test("each try at sharing again waits a Stop's time, then five minutes, never less than asked, until started over")
  func tries() {
    let lifetime = SharingLifetime(serving: HeldServing().serving, pause: ManualClock.never)
    #expect(lifetime.nextTry(atLeast: nil) == HostService.stopHolds)
    #expect(lifetime.nextTry(atLeast: .seconds(400)) == .seconds(400))
    #expect(lifetime.nextTry(atLeast: .seconds(10)) == .seconds(300))
    lifetime.startOver()
    #expect(lifetime.nextTry(atLeast: nil) == HostService.stopHolds)
  }

  @Test(
    "a wait to start again takes the place of one under way, and starting over calls it off",
    .timeLimit(.minutes(1))
  )
  func waits() async {
    let pauses = HeldPauses()
    defer { pauses.cancelAll() }
    let lifetime = SharingLifetime(serving: HeldServing().serving) { try await pauses.pause($0) }
    let started = Mutex<[Int]>([])
    lifetime.after(.seconds(1)) { started.withLock { $0.append(1) } }
    await pauses.asked(for: .seconds(1))
    lifetime.after(.seconds(2)) { started.withLock { $0.append(2) } }
    #expect(pauses.holding(.seconds(1)) == 0)
    await pauses.asked(for: .seconds(2))
    pauses.end(.seconds(2))
    await eventually { started.withLock { $0 } == [2] }
    lifetime.after(.seconds(3)) { started.withLock { $0.append(3) } }
    await pauses.asked(for: .seconds(3))
    lifetime.startOver()
    #expect(pauses.holding(.seconds(3)) == 0)
    await settle()
    #expect(started.withLock { $0 } == [2])
  }
}
