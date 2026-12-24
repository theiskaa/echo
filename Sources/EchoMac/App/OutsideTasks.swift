import Foundation

/// Does `act` from the run loop, outside whichever task asks. For what waits in a loop of its own, such as quitting,
/// where AppKit waits for the answer to `applicationShouldTerminate(_:)`: called inside a task on the main actor, that
/// loop runs no other task, so an answer that needs one never came and Echo stayed open for good.
///
/// - Parameter act: What is done, once the task that asks has let go of the main thread.
func outsideTasks(_ act: @escaping @MainActor () -> Void) {
  RunLoop.main.perform(inModes: [.common]) {
    MainActor.assumeIsolated { act() }
  }
}
