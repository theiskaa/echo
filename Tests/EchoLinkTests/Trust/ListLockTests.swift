import EchoTestClock
import Foundation
import Testing

@testable import EchoLink

@Suite(.timeLimit(.minutes(1)))
struct ListLockTests {
  @Test("a change that waited behind another leaves the lock free first, so another copy of Echo gets its turn")
  func queueLetsOthersIn() async throws {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    #expect(FileManager.default.createFile(atPath: url.path, contents: nil))
    let other = try FileHandle(forUpdating: url)
    defer { try? other.close() }
    #expect(flock(other.fileDescriptor, LOCK_EX) == 0)
    let clock = ManualClock()
    let lock = ListLock(url, clock: clock)
    async let first = lock.holding { $0 }
    await clock.until(asleep: .milliseconds(10))
    // Unstructured: it waits behind the first before the next line runs, and is waited for below.
    let second = Task.immediate { await lock.holding { $0 } }
    #expect(flock(other.fileDescriptor, LOCK_UN) == 0)
    clock.advance(by: .milliseconds(10))
    #expect(await first)
    await clock.until(asleep: .milliseconds(30))
    #expect(flock(other.fileDescriptor, LOCK_EX | LOCK_NB) == 0)
    #expect(flock(other.fileDescriptor, LOCK_UN) == 0)
    clock.advance(by: .milliseconds(30))
    #expect(await second.value)
  }
}
