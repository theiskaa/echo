import EchoLink
import EchoTestClock
import Foundation

@testable import EchoViewer

extension Transfers {
  /// The visit's transfers, none yet, with only the waits at the pace given: the other Mac is never too quiet, and no
  /// time passes on the clock each transfer is timed by.
  ///
  /// - Parameters:
  ///   - source: Where dropped files are read.
  ///   - pause: Waits between pieces at the pace, and for the other Mac to end its side.
  ///   - report: Told every change of the transfer under way.
  init(
    source: FileSource,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    report: @escaping @Sendable (TransferReport) -> Void
  ) {
    self.init(
      source: source,
      pause: pause,
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: report
    )
  }
}
