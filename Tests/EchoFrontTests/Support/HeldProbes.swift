import EchoLink
import EchoTestSupport
import Synchronization
import Testing

/// Probes that each hold until their address is let go, also once their look is stopped, as a handshake under way
/// may, counting how many ran at once.
final class HeldProbes: Sendable {
  private struct State {
    var freed: Set<String> = []
    var all = false
    var running = 0
    var most = 0
  }

  /// Every address asked, in order.
  let asked = Recorder<String>()
  private let state = Mutex(State())
  // Told each time an address or every one is let go, waking the probes held.
  private let freed = Told<Void>()

  /// The most probes that ran at once.
  var most: Int {
    state.withLock { $0.most }
  }

  /// Lets every probe of `address` answer, now and from now on.
  func letGo(_ address: String) {
    state.withLock { _ = $0.freed.insert(address) }
    freed.record(())
  }

  /// Lets every probe answer, now and from now on.
  func letAllGo() {
    state.withLock { $0.all = true }
    freed.record(())
  }

  /// Asks `address`, holding until it is let go; it never answers as sharing.
  func ask(_ address: String) async -> ProbeAnswer {
    asked.record(address)
    state.withLock { state in
      state.running += 1
      state.most = max(state.most, state.running)
    }
    // Unstructured: stopping the look doesn't end the wait.
    await Task {
      await freed.until { self.isFree(address) }
    }
    .value
    state.withLock { $0.running -= 1 }
    return .noAnswer
  }

  private func isFree(_ address: String) -> Bool {
    state.withLock { $0.all || $0.freed.contains(address) }
  }
}
