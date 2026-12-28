import Darwin
import Foundation
import Synchronization

/// A system tool the updater runs, such as `codesign` or `hdiutil`, waited for without blocking a thread. It is stopped
/// when the task waiting for it is cancelled, or once it runs past its limit: asked to quit, then killed, then left
/// behind if even that doesn't end it, so Cancel and Quit never wait on a tool that hangs.
nonisolated enum ChildProcess {
  /// The longest a tool runs. Each takes seconds on a working Mac; the slowest, `spctl`, asks Apple's notary service
  /// over the network, and twice the minute a slow link may take is left for it.
  static let limit = Duration.seconds(120)
  // How long a tool asked to quit, then killed, is given to end before the next step.
  private static let grace = Duration.seconds(5)

  /// Runs `tool` with `arguments` to its end, with no input or output.
  ///
  /// - Parameters:
  ///   - tool: The tool's path.
  ///   - arguments: Its arguments.
  ///   - failure: What a failed, stopped or unstartable run throws.
  ///   - stopsWhenCancelled: Whether cancelling the waiting task stops the tool. Cleanup that must finish, as ejecting
  ///     the image a cancelled update mounted, passes false and is stopped only by the limit.
  ///   - limit: The longest it runs.
  ///   - pause: Waits out `limit`, and the grace after each step of stopping the tool.
  /// - Throws: `failure` unless the tool exits with status 0.
  static func run(
    _ tool: String,
    _ arguments: [String],
    failing failure: UpdateFailure,
    stopsWhenCancelled: Bool = true,
    limit: Duration = limit,
    pause: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) async throws(UpdateFailure) {
    guard await succeeds(tool, arguments, stopsWhenCancelled: stopsWhenCancelled, limit: limit, pause: pause) else {
      throw failure
    }
  }

  /// Runs `tool` as ``run(_:_:failing:stopsWhenCancelled:limit:pause:)`` does, for cleanup whose failure only needs
  /// noting.
  ///
  /// - Parameters:
  ///   - tool: The tool's path.
  ///   - arguments: Its arguments.
  ///   - stopsWhenCancelled: Whether cancelling the waiting task stops the tool.
  ///   - limit: The longest it runs.
  ///   - pause: Waits out `limit`, and the grace after each step of stopping the tool.
  /// - Returns: Whether the tool exited with status 0.
  static func succeeds(
    _ tool: String,
    _ arguments: [String],
    stopsWhenCancelled: Bool = true,
    limit: Duration = limit,
    pause: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) async -> Bool {
    let process = quiet(tool, arguments)
    // Resumed once: by the tool ending, by a start that failed, or by giving up on a tool that won't end.
    let waiting = Mutex<CheckedContinuation<Bool, Never>?>(nil)
    let end: @Sendable (Bool) -> Void = { ended in
      let waiter = waiting.withLock { $0.take() }
      waiter?.resume(returning: ended)
    }
    let (stop, endStopping) = stopper(process, pause: pause, end: end)
    let timer = Mutex<Task<Void, Never>?>(nil)
    let overran = Atomic(false)
    defer {
      timer.withLock { $0?.cancel() }
      endStopping()
    }
    let ended = await withTaskCancellationHandler {
      await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
        waiting.withLock { $0 = continuation }
        process.terminationHandler = { _ in end(true) }
        do {
          try process.run()
        } catch {
          process.terminationHandler = nil
          end(false)
          return
        }
        // Unstructured: the limit, from the moment the tool runs; cancelled as soon as it ends.
        let limiting = Task {
          // A limit that passed just as the tool ended must not stop it: its number may be another process's by then.
          guard (try? await pause(limit)) != nil, !Task.isCancelled else { return }
          overran.store(true, ordering: .relaxed)
          stop()
        }
        timer.withLock { $0 = limiting }
        // Cancelled before the tool started, the handler below had nothing to stop.
        if stopsWhenCancelled, Task.isCancelled {
          stop()
        }
      }
    } onCancel: {
      // A tool not yet started can't be stopped; the check after it starts catches that case.
      if stopsWhenCancelled, process.isRunning {
        stop()
      }
    }
    let succeeded = ended && process.terminationReason == .exit && process.terminationStatus == 0
    if !succeeded, !(stopsWhenCancelled && Task.isCancelled) {
      let name = URL(filePath: tool).lastPathComponent
      let how = ended ? ending(of: process) : "it didn't start, or didn't end once killed"
      let limited = overran.load(ordering: .relaxed) ? ", stopped at its limit" : ""
      Log.updates.error("\(name, privacy: .public) failed: \(how + limited, privacy: .public)")
    }
    return succeeded
  }

  // Only for a tool that ended: asking one that runs, or never ran, stops Echo.
  private static func ending(of process: Process) -> String {
    let kind = process.terminationReason == .exit ? "status" : "signal"
    return "\(kind) \(process.terminationStatus)"
  }

  // The tool, with no input or output.
  private static func quiet(_ tool: String, _ arguments: [String]) -> Process {
    let process = Process()
    process.executableURL = URL(filePath: tool)
    process.arguments = arguments
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    return process
  }

  // Stops `process` once, however often `stop` is asked: asked to quit, then killed, then given up on with
  // `end(false)`, a grace apart. `ended` cancels the stopping once the tool ended.
  private static func stopper(
    _ process: Process,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    end: @escaping @Sendable (Bool) -> Void
  ) -> (stop: @Sendable () -> Void, ended: @Sendable () -> Void) {
    let stopping = Mutex<Task<Void, Never>?>(nil)
    let stop: @Sendable () -> Void = {
      stopping.withLock { task in
        guard task == nil else { return }
        // Unstructured: stopping runs on its own, ended by the tool ending, and gives up on a tool that won't.
        task = Task {
          process.terminate()
          guard (try? await pause(grace)) != nil, !Task.isCancelled else { return }
          kill(process.processIdentifier, SIGKILL)
          guard (try? await pause(grace)) != nil else { return }
          end(false)
        }
      }
    }
    return (stop, { stopping.withLock { $0?.cancel() } })
  }
}
