import EchoLink
import Observation

/// The look for the other Macs, and the directory it fills: the paired Macs, the tailnet's list and this network's,
/// and whether each answers as sharing.
@MainActor
@Observable
package final class MacSearch {
  /// Asks the Mac at an address, as an identity, whether it is sharing, taking only the key given if any: its key when
  /// it is, else why it gave no answer.
  package typealias Ask = @Sendable (String, Identity, KeyHash?) async -> ProbeAnswer

  // What one look hears, each as it comes: a list, or what an address answered.
  private enum Heard: Sendable {
    case tailnet([FoundMac])
    case network(NearbyLook)
    case answer(String, ProbeAnswer)
  }

  private static let probesAtOnce = 4

  /// The paired Macs, the Macs found in the last look and what each answered, and which of them are one Mac.
  package private(set) var directory = MacDirectory()
  /// Whether a look is under way.
  package private(set) var isLooking = false
  /// What the last look to end heard; nil before one has.
  package private(set) var lastLook: LookReport?

  @ObservationIgnored private let nearby: Nearby
  @ObservationIgnored private let tailnet: Tailnet
  @ObservationIgnored private let probe: Ask
  @ObservationIgnored private var looking: Task<Void, Never>?
  // Who asked for another look once the one under way ends, as a list changed while it ran.
  @ObservationIgnored private var again: Identity?
  // The only tailnet addresses the look under way keeps from its list, once a list it may have read was let go.
  @ObservationIgnored private var tailnetKept: Set<String>?

  /// Creates a search that hasn't looked yet.
  ///
  /// - Parameters:
  ///   - nearby: The Macs on this network.
  ///   - tailnet: The person's tailnet.
  ///   - ask: Asks a Mac whether it is sharing.
  package init(nearby: Nearby, tailnet: Tailnet, ask: @escaping Ask = LinkDialer.ask) {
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
    tailnetKept = nil
    // Unstructured: one look, which the next call may repeat.
    looking = Task { await self.lookOnce(as: identity) }
  }

  /// Stops the look under way, as this device leaves for the background, so nothing is asked of the network while
  /// away: what it heard so far stays, nothing it hears from now on is kept, and the next look starts afresh.
  package func stop() {
    again = nil
    looking?.cancel()
    looking = nil
    isLooking = false
  }

  /// Looks once more: now, or as soon as the look under way ends, as one under way may have read the tailnet's Macs
  /// before a list of them changed.
  ///
  /// - Parameter identity: Who asks.
  package func lookAgain(as identity: Identity) {
    guard looking == nil else {
      again = identity
      return
    }
    look(as: identity)
  }

  /// Lets go of the tailnet's Macs at any other address, at once and from the look under way, as a list they came on
  /// was let go: their rows go with them, with no look to wait for.
  ///
  /// - Parameter addresses: The tailnet addresses still kept.
  package func keepOnTailnet(only addresses: Set<String>) {
    directory.onTailnet = directory.onTailnet.filter { addresses.contains($0.address) }
    tailnetKept = addresses
  }

  /// Keeps the paired Macs as they are now.
  ///
  /// - Parameter macs: The paired Macs.
  package func paired(_ macs: [PairedMac]) {
    directory.paired = macs
  }

  // One look. The paired Macs are asked at once, where each was opened, while Tailscale is asked for the tailnet's
  // Macs and the local network is browsed; the Macs on each list are asked as it comes, whichever comes first. At
  // most four are asked at once in all, so a large tailnet never opens dozens of handshakes; each answer shows as it
  // comes. Once the look is stopped, what it hears is dropped and nothing more is asked, so it never changes what the
  // look after it found.
  private func lookOnce(as identity: Identity) async {
    let nearby = nearby
    let tailnet = tailnet
    let probe = probe
    var waiting = directory.paired.compactMap(\.address)
    var queued = Set(waiting)
    var answers: [String: ProbeAnswer] = [:]
    // Always heard before the group ends, as the browse ends with the look.
    var heardNetwork = NearbyLook(macs: [], browse: .failed("not heard"))
    var running = 0
    await withTaskGroup(of: Heard.self) { group in
      group.addTask { .network(await nearby.look()) }
      group.addTask { .tailnet(await tailnet.macs()) }
      while true {
        while running < Self.probesAtOnce, !waiting.isEmpty {
          let address = waiting.removeFirst()
          let expecting = directory.expecting(at: address)
          running += 1
          group.addTask { .answer(address, await probe(address, identity, expecting)) }
        }
        guard let heard = await group.next() else {
          return
        }
        guard !Task.isCancelled else {
          group.cancelAll()
          return
        }
        switch heard {
        case .tailnet(let macs):
          let kept = tailnetKept
          directory.onTailnet = macs.filter { kept?.contains($0.address) ?? true }
        case .network(let look):
          directory.onNetwork = look.macs
          heardNetwork = look
        case .answer(let address, let answered):
          running -= 1
          directory.answered(address, with: answered.key)
          answers[address] = answered
        }
        let more = directory.toAsk(besides: queued)
        waiting += more
        queued.formUnion(more)
      }
    }
    guard !Task.isCancelled else {
      return
    }
    directory.forgetAnswers(besides: queued)
    let report = LookReport(directory: directory, browse: heardNetwork.browse, answers: answers)
    Log.finding.notice("\(report.line, privacy: .public)")
    lastLook = report
    looking = nil
    isLooking = false
    if let identity = again {
      again = nil
      look(as: identity)
    }
  }
}
