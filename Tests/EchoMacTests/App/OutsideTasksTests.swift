import CoreFoundation
import Testing

@testable import EchoMac

@MainActor
struct OutsideTasksTests {
  // Passed only when no other task runs meanwhile: the one that does ends the loop.
  private static let limit: CFTimeInterval = 5

  @Test("while something asked for by a task waits in a loop of its own, as quitting does, other tasks still run")
  func othersRun() async {
    let other = await withCheckedContinuation { told in
      outsideTasks {
        // Unstructured: it stands for the answer quitting waits for, and ends the loop, which stands for AppKit's. Come
        // too late, it is cancelled: it would end the test run's own loop, and the run with it.
        let other = Task {
          guard !Task.isCancelled else { return false }
          CFRunLoopStop(CFRunLoopGetMain())
          return true
        }
        CFRunLoopRunInMode(.defaultMode, Self.limit, false)
        other.cancel()
        told.resume(returning: other)
      }
    }
    #expect(await other.value)
  }
}
