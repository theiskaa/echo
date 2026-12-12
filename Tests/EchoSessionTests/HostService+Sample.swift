import EchoLink

@testable import EchoHost

extension HostService {
  /// A service as a test of two sessions gives it: with no advert and no tailnet, no files landing, and a screen
  /// whose lock never says anything.
  init<C: Clock>(
    identity: Identity,
    name: String,
    store: PairedMacsStore,
    clock: C,
    capturing: @escaping @Sendable (_ showingPointer: Bool) -> Capturing,
    posting: @escaping @Sendable () async -> Posting,
    report: @escaping @Sendable (HostState) -> Void
  ) where C.Duration == Duration {
    self.init(
      identity: identity,
      name: name,
      store: store,
      advert: nil,
      tailnet: nil,
      clock: clock,
      machine: Machine(
        capturing: capturing,
        posting: posting,
        landing: { .refusing },
        locks: { AsyncStream { $0.finish() } }
      ),
      report: report
    )
  }
}
