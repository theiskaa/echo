import EchoHost
import EchoLink
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoMac

/// The service's run and stop as a test holds them. Each run is held until the test ends it, whatever cancels it, and
/// each stop, when stops are held, until the test lets it return. Services are numbered from 1 in the order they first
/// run or stop, and ``log`` says what each did, in order; ``decided`` keeps each answer one was told.
final class HeldServing: Sendable {
  /// What a service did.
  enum Step: Equatable {
    /// It began to run.
    case run(Int)
    /// Its run's task was cancelled.
    case cancelled(Int)
    /// It was asked to stop.
    case stop(Int)
    /// It was asked to stop, as another account came in front.
    case stopBehind(Int)
  }

  /// An answer to a request, as a service was told it.
  struct Decision {
    /// Whether the person allowed it.
    let allowed: Bool
    /// The id of the request.
    let id: String
    /// What it was given with.
    let choice: PromptChoice
  }

  private struct Held {
    // Kept, so a service let go can't be taken for one made after it at the same address.
    var services: [HostService] = []
    var runs: [Int: CheckedContinuation<LinkError, Never>] = [:]
    var stops: [Int: CheckedContinuation<Void, Never>] = [:]
    var log: [Step] = []
  }

  private let held = Mutex(Held())
  private let holdsStops: Bool
  /// Every answer the services were told.
  let decided = Told<Decision>()

  /// Holds every run, and every stop when `holdsStops`.
  ///
  /// - Parameter holdsStops: Whether stops are held until ``finishStop(_:)``; else they return at once.
  init(holdsStops: Bool = false) {
    self.holdsStops = holdsStops
  }

  /// The seam to hand the controller.
  var serving: Serving {
    Serving(
      run: { service throws(LinkError) in
        let error = await self.run(service)
        throw error
      },
      stop: { await self.stop($0, otherAccount: $1) },
      decide: { self.decided.record(Decision(allowed: $1, id: $2, choice: $3)) }
    )
  }

  /// What each service did, in order.
  var log: [Step] {
    held.withLock { $0.log }
  }

  /// How many runs began.
  var runs: Int {
    log.count { if case .run = $0 { true } else { false } }
  }

  /// Waits until run `number` began.
  ///
  /// - Parameter number: The service's number.
  func ran(_ number: Int) async {
    await eventually { self.log.contains(.run(number)) }
  }

  /// Ends run `number` with `error`, as the service's run ends.
  ///
  /// - Parameters:
  ///   - number: The service's number.
  ///   - error: What the run throws.
  func end(run number: Int, throwing error: LinkError) {
    let run = held.withLock { $0.runs.removeValue(forKey: number) }
    run?.resume(returning: error)
  }

  /// Lets the held stop of service `number` return.
  ///
  /// - Parameter number: The service's number.
  func finishStop(_ number: Int) {
    let stop = held.withLock { $0.stops.removeValue(forKey: number) }
    stop?.resume()
  }

  /// Ends every held run as closed and lets every held stop return, so nothing a test leaves held outlives it.
  func endAll() {
    let (runs, stops) = held.withLock { state in
      defer {
        state.runs = [:]
        state.stops = [:]
      }
      return (Array(state.runs.values), Array(state.stops.values))
    }
    for run in runs {
      run.resume(returning: .closed)
    }
    for stop in stops {
      stop.resume()
    }
  }

  private func number(_ service: HostService) -> Int {
    held.withLock { state in
      if let index = state.services.firstIndex(where: { $0 === service }) {
        return index + 1
      }
      state.services.append(service)
      return state.services.count
    }
  }

  private func run(_ service: HostService) async -> LinkError {
    let number = number(service)
    return await withTaskCancellationHandler {
      await withCheckedContinuation { (run: CheckedContinuation<LinkError, Never>) in
        held.withLock { state in
          state.runs[number] = run
          state.log.append(.run(number))
        }
      }
    } onCancel: {
      held.withLock { $0.log.append(.cancelled(number)) }
    }
  }

  private func stop(_ service: HostService, otherAccount: Bool) async {
    let number = number(service)
    let step = otherAccount ? Step.stopBehind(number) : .stop(number)
    guard holdsStops else {
      held.withLock { $0.log.append(step) }
      return
    }
    await withCheckedContinuation { (stop: CheckedContinuation<Void, Never>) in
      held.withLock { state in
        state.stops[number] = stop
        state.log.append(step)
      }
    }
  }
}
