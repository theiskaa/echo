import EchoFront
import EchoHost
import EchoLink
import Observation

/// The service sharing this Mac, from its start to its stop: one run at a time, each listening only once the run before
/// has let go of the port; a service switched off winding down behind, counted until it has; and the waits before
/// sharing that couldn't listen starts again.
@Observable
final class SharingLifetime {
  /// Services still winding down after sharing was switched off, whose sessions may still post until they end.
  private(set) var stopsUnderway = 0
  /// The service sharing this Mac, while it is shared.
  @ObservationIgnored private(set) var service: HostService?
  // The task the service runs in, which stopping cancels.
  @ObservationIgnored private var task: Task<Void, Never>?
  // The last service switched off winding down, which quitting waits for.
  @ObservationIgnored private var winding: Task<Void, Never>?
  // Sharing that couldn't listen is started again later: how many times so far, and the wait for the next.
  @ObservationIgnored private var tries = 0
  @ObservationIgnored private let again: Hold
  @ObservationIgnored private let serving: Serving

  /// No service yet.
  ///
  /// - Parameters:
  ///   - serving: How each service runs and stops.
  ///   - pause: Waits.
  init(serving: Serving, pause: @escaping @Sendable (Duration) async throws -> Void) {
    self.serving = serving
    again = Hold(pause: pause)
  }

  /// Makes the service and runs it once the run before has ended, held first when `held`. What it reports reaches
  /// `heard` while it is this Mac's service; a run that ends but by being cancelled reaches `failed`, whichever service
  /// is this Mac's by then; and `ended` is called once the run has ended while it is still this Mac's service.
  ///
  /// - Parameters:
  ///   - held: Whether it starts closed for an update, letting no Mac in.
  ///   - make: Makes the service, with what it calls with every change.
  ///   - heard: Hears each change.
  ///   - failed: Hears why the run ended.
  ///   - ended: Called once the run of this Mac's service has ended.
  func start(
    held: Bool,
    make: (_ report: @escaping @Sendable (HostState) -> Void) -> HostService,
    heard: @escaping @MainActor (HostState) async -> Void,
    failed: @escaping @MainActor (LinkError) -> Void,
    ended: @escaping @MainActor () -> Void
  ) {
    let (states, report) = AsyncStream<HostState>.makeStream()
    let service = make { report.yield($0) }
    let previous = task
    let run = serving.run
    self.service = service
    // Unstructured: sharing lasts until the person turns it off, which cancels it. It starts listening only once the
    // previous listener has let go of the port; started while Echo is closed for an update, it lets no Mac in.
    task = Task {
      await previous?.value
      if held {
        await service.hold(true)
      }
      await withDiscardingTaskGroup { group in
        group.addTask {
          do throws(LinkError) {
            try await run(service)
          } catch {
            report.yield(HostState())
            report.finish()
            if error != .closed {
              Log.sharing.error("Sharing stopped: \(String(describing: error), privacy: .public)")
              await failed(error)
            }
          }
        }
        for await state in states where self.service === service {
          await heard(state)
        }
      }
      if self.service === service {
        ended()
      }
    }
  }

  /// Stops the service at once; it winds down behind, counted in ``stopsUnderway`` until it has, and then its run is
  /// cancelled.
  ///
  /// - Parameter otherAccount: Whether it stops as another account came in front, which its viewer is told.
  func stop(otherAccount: Bool = false) {
    let task = task
    let stopping = service
    let stop = serving.stop
    stopsUnderway += 1
    // Unstructured: turning sharing off returns at once; the service winds down behind it, which an update and
    // quitting wait for.
    winding = Task { [winding] in
      if let stopping {
        await stop(stopping, otherAccount)
      }
      task?.cancel()
      await winding?.value
      stopsUnderway -= 1
    }
    service = nil
  }

  /// Lets the service go without stopping it, as its run ended while Echo is closed.
  func forget() {
    service = nil
  }

  /// Stops the service sharing this Mac and returns once its session is over, and that of one switched off just before,
  /// as before Echo quits: its run goes on until cancelled.
  func stopAndWait() async {
    if let service {
      await serving.stop(service, false)
    }
    await winding?.value
  }

  /// Cancels the run and waits for it to end, as before a new copy of Echo listens: `stopping` is let go, but a service
  /// started meanwhile stays.
  ///
  /// - Parameter stopping: The service to let go.
  func letGo(_ stopping: HostService?) async {
    let task = task
    task?.cancel()
    await task?.value
    if service === stopping {
      service = nil
    }
  }

  /// The wait before sharing that couldn't listen starts again, counting this try: ``ShareAgain``'s, never shorter
  /// than `atLeast`.
  ///
  /// - Parameter atLeast: The least it may be, as while a Stop still holds.
  /// - Returns: The wait.
  func nextTry(atLeast: Duration?) -> Duration {
    defer { tries += 1 }
    return max(ShareAgain.wait(after: tries), atLeast ?? .zero)
  }

  /// Calls `start` once `wait` has passed, in place of a wait still under way.
  ///
  /// - Parameters:
  ///   - wait: How long to wait.
  ///   - start: What starts sharing.
  func after(_ wait: Duration, _ start: @escaping @MainActor () -> Void) {
    // Turning sharing off or on stops the wait.
    again.start(for: wait, then: start)
  }

  /// Calls off a wait to start again and counts the tries from none, as the person switched sharing or another
  /// account came or went in front.
  func startOver() {
    again.stop()
    tries = 0
  }
}
