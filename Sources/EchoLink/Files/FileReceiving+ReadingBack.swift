import Dispatch
import EchoWire

extension FileReceiving {
  // What reading back what a taken up transfer held came to.
  enum ReadBack {
    // Read back: where it stands, and what is held as it is once read back.
    case held(FileHeld, PartialArrival)
    // The sender failed first, as one that cancelled does, refused, or is gone; or the person cancelled.
    case stopped
    // Another transfer waits, or none can come.
    case gaveWay
  }

  // Reads back what `partial` held, unless `stopped` is told first, or `another` returns: either stops it at once,
  // however much there is to read back.
  //
  // - Returns: What it came to; nil once the task is cancelled.
  static func readBack(
    _ partial: PartialArrival,
    stopped: AsyncStream<Void>,
    another: (@Sendable () async -> Void)?
  ) async -> ReadBack? {
    // A read holds its thread to its end, however long. On a thread of its own it leaves the few every task shares to
    // the tasks that stop it.
    let reading = DispatchQueue(label: "dev.theiskaa.echo.read-back", qos: .userInitiated)
    return await withTaskGroup(of: ReadBack?.self) { group in
      group.addTask(executorPreference: reading) {
        var partial = partial
        return partial.readBack()
          .map { .held($0, partial) }
      }
      group.addTask {
        for await _ in stopped {
          return .stopped
        }
        return nil
      }
      if let another {
        group.addTask {
          await another()
          return Task.isCancelled ? nil : .gaveWay
        }
      }
      for await came in group {
        if let came {
          group.cancelAll()
          return came
        }
      }
      return nil
    }
  }
}
