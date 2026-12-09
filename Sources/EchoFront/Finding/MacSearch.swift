import EchoLink
import Observation

/// The look for the other Macs, and the directory it fills: the paired Macs, the tailnet's list and this network's,
/// and whether each answers as sharing.
@MainActor
@Observable
package final class MacSearch {
  /// Asks the Mac at an address, as an identity, whether it is sharing, taking only the key given if any; its key when
  /// it is.
  package typealias Ask = @Sendable (String, Identity, KeyHash?) async -> KeyHash?

  private static let probesAtOnce = 4

  /// The paired Macs, the Macs found in the last look and what each answered, and which of them are one Mac.
  package private(set) var directory = MacDirectory()
  /// Whether a look is under way.
  package private(set) var isLooking = false
  /// Whether a look has ended, so the directory holds what one found.
  package private(set) var hasLooked = false

  @ObservationIgnored private let nearby: Nearby
  @ObservationIgnored private let tailnet: Tailnet
  @ObservationIgnored private let probe: Ask
  @ObservationIgnored private var looking: Task<Void, Never>?

  /// Creates a search that hasn't looked yet.
  ///
  /// - Parameters:
  ///   - nearby: The Macs on this network.
  ///   - tailnet: The person's tailnet.
  ///   - ask: Asks a Mac whether it is sharing.
  package init(nearby: Nearby, tailnet: Tailnet, ask: @escaping Ask = LinkDialer.sharingKey) {
    self.nearby = nearby
    self.tailnet = tailnet
    probe = ask
  }

  /// Looks for the other Macs once: the tailnet's list and the local network's, then whether each answers as sharing.
  /// A look under way is not started again.
  ///
  /// - Parameter identity: Who asks.
  package func look(as identity: Identity) {
    guard looking == nil else {
      return
    }
    isLooking = true
    // Unstructured: one look, which the next call may repeat. The paired Macs are asked at once, where each was
    // opened, while Tailscale is asked for the tailnet's Macs and the local network is browsed; those are asked as
    // each list comes.
    looking = Task {
      async let networkMacs = nearby.macs()
      let paired = directory.paired.compactMap(\.address)
      async let pairedAsked: Void = ask(paired, as: identity)
      directory.onTailnet = await tailnet.macs()
      // The local network's Macs from the last look are asked with the tailnet's, as they are most likely still there.
      let first = directory.toAsk(besides: Set(paired))
      await ask(first, as: identity)
      await pairedAsked
      directory.onNetwork = await networkMacs
      let then = directory.toAsk(besides: Set(paired + first))
      await ask(then, as: identity)
      // A look stopped keeps what it heard and ends nothing: the look after it may be under way.
      guard !Task.isCancelled else {
        return
      }
      directory.forgetAnswers(besides: Set(paired + first + then))
      let asked = paired.count + first.count + then.count
      let onTailnet = directory.onTailnet.count
      let nearby = directory.onNetwork.count
      Log.finding.info("Found \(onTailnet) on the tailnet, \(nearby) nearby; asked \(asked)")
      looking = nil
      isLooking = false
      hasLooked = true
    }
  }

  /// Stops the look under way, as this device leaves for the background, so nothing is asked of the network while
  /// away: what it heard so far stays, and the next look starts afresh.
  package func stop() {
    looking?.cancel()
    looking = nil
    isLooking = false
  }

  /// Keeps the paired Macs as they are now.
  ///
  /// - Parameter macs: The paired Macs.
  package func paired(_ macs: [PairedMac]) {
    directory.paired = macs
  }

  // Asks each Mac whether it is sharing, four at a time, so a large tailnet never opens dozens of handshakes at once;
  // each answer shows as it comes. A paired Mac's route is asked with its key.
  private func ask(_ macs: [String], as identity: Identity) async {
    var waiting = macs.map { ($0, directory.expecting(at: $0)) }[...]
    let probe = probe
    await withTaskGroup(of: (String, KeyHash?).self) { group in
      func next() {
        guard let (asking, expecting) = waiting.popFirst() else {
          return
        }
        group.addTask {
          (asking, await probe(asking, identity, expecting))
        }
      }
      for _ in 0..<Self.probesAtOnce {
        next()
      }
      for await (address, answered) in group {
        directory.answered(address, with: answered)
        next()
      }
    }
  }
}
