import EchoLink
import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("a port a copy of Echo quitting still holds is listened on again until it is let go")
  func listensOnceLetGo() async throws {
    let tries = Mutex(0)
    let (service, _, clock, _) = try make(listen: { _, _ throws(LinkError) in
      let tried = tries.withLock {
        $0 += 1
        return $0
      }
      guard tried > 2 else {
        throw .cantListen
      }
      try? await ManualClock.never(.seconds(1))
      throw .closed
    })
    let running = Task { try await service.run() }
    for tried in 1...2 {
      await eventually { tries.withLock { $0 } == tried && clock.sleeping == 1 }
      clock.advance(by: HostService.listenRetry)
    }
    await eventually { tries.withLock { $0 } == 3 }
    running.cancel()
    await #expect(throws: LinkError.closed) { try await running.value }
  }

  @Test("a port that stays held is said once listening was tried for a while, never left silent")
  func cantListenSaid() async throws {
    let tries = Mutex(0)
    let (service, _, clock, _) = try make(listen: { _, _ throws(LinkError) in
      tries.withLock { $0 += 1 }
      throw .cantListen
    })
    let running = Task { try await service.run() }
    for tried in 1..<HostService.listenTries {
      await eventually { tries.withLock { $0 } == tried && clock.sleeping == 1 }
      clock.advance(by: HostService.listenRetry)
    }
    await #expect(throws: LinkError.cantListen) { try await running.value }
    #expect(tries.withLock { $0 } == HostService.listenTries)
  }

  @Test("a listener that ran a while before it failed has all its tries again, so outages far apart never add up")
  func triesStartAgain() async throws {
    let tries = Mutex(0)
    let clock = Mutex<ManualClock?>(nil)
    let (service, _, manual, _) = try make(listen: { _, _ throws(LinkError) in
      let tried = tries.withLock {
        $0 += 1
        return $0
      }
      // Every other listen runs a minute first, as one that failed long after it began.
      if tried.isMultiple(of: 2) {
        clock.withLock { $0 }?
          .advance(by: .seconds(60))
      }
      throw .cantListen
    })
    clock.withLock { $0 = manual }
    let running = Task { try await service.run() }
    for tried in 1..<(2 * HostService.listenTries) {
      await eventually { tries.withLock { $0 } == tried && manual.sleeping == 1 }
      manual.advance(by: HostService.listenRetry)
    }
    await eventually { tries.withLock { $0 } == 2 * HostService.listenTries }
    #expect(manual.sleeping == 1)
    running.cancel()
    await #expect(throws: LinkError.closed) { try await running.value }
  }
}
