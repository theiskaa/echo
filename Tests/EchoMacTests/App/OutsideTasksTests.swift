import CoreFoundation
import Testing

@testable import EchoMac

@MainActor
struct OutsideTasksTests {
  // Passed only when no other task runs meanwhile: the one that does ends the loop.
  private static let limit: CFTimeInterval = 5

  @Test("while something asked for by a task waits in a loop of its own, as quitting does, other tasks still run")
  func othersRun() async {
    // A test that runs the main loop inside its own task, as GlyphSettleTests does, may take in what is asked here, and
    // no other task runs there. So it is asked again, which waits until that test is over.
    var ran = await otherRan()
    for _ in 1...2 where ran == nil {
      ran = await otherRan()
    }
    #expect(ran == true)
  }

  // Whether another task ran while this waited in a loop of its own; nil where some task's loop took this in.
  private func otherRan() async -> Bool? {
    let other: Task<Bool, Never>? = await withCheckedContinuation { told in
      outsideTasks {
        guard withUnsafeCurrentTask(body: { $0 == nil }) else {
          return told.resume(returning: nil)
        }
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
    return await other?.value
  }
}
