import EchoLink
import EchoWire
import Observation

/// The look for the other Macs, and the directory it fills: the paired Macs, the tailnet's list and this network's,
/// and whether each answers as sharing.
@MainActor
@Observable
package final class MacSearch {
  /// Asks the Mac at an address, as an identity, whether it is sharing, taking only the key given if any: its key when
  /// it is, else why it gave no answer.
  package typealias Ask = @Sendable (String, Identity, KeyHash?) async -> ProbeAnswer

  // What one look hears, each as it comes: a list, what an address answered, or that a probe of any look ended.
  private enum Heard: Sendable {
    case tailnet([FoundMac])
    case network(NearbyLook)
    case answer(String, ProbeAnswer)
    case slotFree
  }

  private static let probesAtOnce = 4

  /// The paired Macs, the Macs found in the last look and what each answered, and which of them are one Mac.
  package private(set) var directory = MacDirectory()
  /// Whether a look is under way.
  package private(set) var isLooking = false
  /// What the last look to end heard; nil before one has.
  package private(set) var lastLook: LookReport?
  /// Whether Local Network is off for Echo, or its alert still waits for the person's answer, as last found: by a
  /// look's browse of this network, or sooner by a Mac it asked there.
  package private(set) var localNetworkOff = false
  /// Whether the last look had a tunnel to ask Macs through, as Tailscale's; true until one has looked, and where
  /// nothing says whether one is up, as on a Mac.
  package private(set) var hasTunnel = true

  @ObservationIgnored private let nearby: Nearby
  @ObservationIgnored private let tailnet: Tailnet
  @ObservationIgnored private let probe: Ask
  @ObservationIgnored private let tunnel: (@Sendable () async -> Bool)?
  @ObservationIgnored private var looking: Task<Void, Never>?
  // Who asked for another look once the one under way ends, as a list changed while it ran.
  @ObservationIgnored private var again: Identity?
  // The only tailnet Macs the look under way keeps from its list, by address, once a list it may have read was let
  // go.
  @ObservationIgnored private var tailnetKept: [String: FoundMac]?
  // The probes running now, of every look, a stopped one's too until each ends: never more than four in all.
  @ObservationIgnored private var probing = 0
  // Looks waiting for a probe to end, so they may start another.
  @ObservationIgnored private var slotWaiters: [CheckedContinuation<Void, Never>] = []

  /// Creates a search that hasn't looked yet.
  ///
  /// - Parameters:
  ///   - nearby: The Macs on this network.
  ///   - tailnet: The person's tailnet.
  ///   - tunnel: Whether this device's path goes through a tunnel now, as Tailscale's does, asked first in each look:
  ///     without one, no address in Tailscale's ranges is asked in that look, whatever the directory remembers; nil
  ///     where the tailnet's own list says what is there, as on a Mac.
  ///   - ask: Asks a Mac whether it is sharing.
  package init(
    nearby: Nearby,
    tailnet: Tailnet,
    tunnel: (@Sendable () async -> Bool)? = nil,
    ask: @escaping Ask = LinkDialer.ask
  ) {
    self.nearby = nearby
    self.tailnet = tailnet
    self.tunnel = tunnel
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

  /// Waits for the look under way to end, or to be stopped; at once with none.
  package func lookEnds() async {
    await looking?.value
  }

  /// Keeps only these of the tailnet's Macs, under the names given, at once and in the look under way, as a list they
  /// came on was let go: the rows only it had go with it, and a row it named takes the name a list still kept gives,
  /// with no look to wait for. What the look under way hasn't asked yet of the rest isn't asked.
  ///
  /// - Parameter macs: The tailnet's Macs still kept.
  package func keepOnTailnet(_ macs: [FoundMac]) {
    let kept = Dictionary(macs.map { ($0.address, $0) }) { first, _ in first }
    directory.onTailnet = directory.onTailnet.compactMap { kept[$0.address] }
    tailnetKept = kept
  }

  /// Keeps the paired Macs as they are now.
  ///
  /// - Parameter macs: The paired Macs.
  package func paired(_ macs: [PairedMac]) {
    directory.paired = macs
  }

  /// The paired Mac a visit got into answers as sharing where its row shows it, whatever a look before said: one that
  /// gave no answer as it dozed reads "Can't reach" no more once the visit ends, though its session ended before the
  /// paired Macs were read. Its row stays where it was. One the visit found gone since answers no more
  /// (``ended(_:)``).
  ///
  /// - Parameter visit: The visit.
  package func reached(by visit: Visit) {
    guard let key = visit.state.gotInto, !visit.state.phase.foundNobody else {
      return
    }
    directory.reached(key)
  }

  /// A visit ended, or is about to be left. One with nobody there found its Mac gone, whatever a look before heard of
  /// it, and though the Mac let this device in before, until a look hears it again (``heardAgain(_:)``).
  ///
  /// - Parameter visit: The visit; one whose Mac answers changes nothing.
  package func ended(_ visit: Visit) {
    guard visit.state.phase.foundNobody || visit.state.isSilent,
      let address = visit.shown?.listed(in: directory.listed)?.address
    else {
      return
    }
    directory.fellSilent(address)
  }

  // One look. Whether a tunnel is up is asked first, and nothing else starts before it answers; without one, no
  // address in Tailscale's ranges is asked. The paired Macs are asked at once, where each was opened, while Tailscale
  // is asked for the tailnet's Macs and the local network is browsed; the Macs on each list are asked as it comes,
  // whichever comes first, the tailnet's only once this look's list came and this network's only once its browse did,
  // as a network left may have given the last. Until the browse came, only half the Macs that aren't paired are asked,
  // so a list's fast answers never spend what a Mac heard nearby needs. What to ask next is chosen as each probe
  // starts, from the directory as it is then, so a Mac heard now goes before a kept one already waiting, and one let
  // go meanwhile isn't asked. At most four are asked at once of every look together, and at most 24 that aren't paired
  // in one look, so a large tailnet never opens dozens of handshakes; each answer shows as it comes. Once the look is
  // stopped, nothing more starts and what it hears is dropped, so it never changes what the look after it found.
  private func lookOnce(as identity: Identity) async {
    guard !Task.isCancelled else {
      return
    }
    let up = await tunnel?() ?? true
    guard !Task.isCancelled else {
      return
    }
    hasTunnel = up
    if !up {
      Log.finding.notice("Tailnet: skipped, no tunnel")
      directory.onTailnet = []
    }
    directory.lookBegins()
    let nearby = nearby
    let tailnet = tailnet
    var progress = LookProgress()
    var answers: [String: ProbeAnswer] = [:]
    // Always heard before the group ends, as the browse ends with the look.
    var heardNetwork = NearbyLook(macs: [], browse: .failed("not heard"))
    await withTaskGroup(of: Heard.self) { group in
      group.addTask { .network(await nearby.look()) }
      if up {
        group.addTask { .tailnet(await tailnet.macs()) }
      }
      var waitingForSlot = false
      while true {
        while let address = progress.nextAddress(in: directory) {
          // Reached only through Tailscale's tunnel, which is down: not asked, and said so.
          let unreachable = !up && TailnetRoute.address(address) != nil
          if !unreachable, probing >= Self.probesAtOnce {
            if !waitingForSlot {
              waitingForSlot = true
              group.addTask { [weak self] in
                await self?.slotFreed()
                return .slotFree
              }
            }
            break
          }
          progress.note(directory.ask(address))
          if unreachable {
            directory.answered(address, with: nil)
            answers[address] = .tailscaleOff
          } else {
            start(address, as: identity, in: &group)
          }
        }
        guard let heard = await group.next() else {
          return
        }
        guard !Task.isCancelled else {
          await stopped(heard, group: &group)
          return
        }
        switch heard {
        case .tailnet(let macs):
          let kept = tailnetKept
          directory.onTailnet = macs.compactMap { kept == nil ? $0 : kept?[$0.address] }
          progress.heardTailnet()
        case .network(let look):
          directory.onNetwork = look.macs
          heardNetwork = look
          localNetworkOff = look.browse == .held || look.browse == .refused
          progress.heardNetwork()
        case .answer(let address, let answered):
          freeSlot()
          // A launch's first look browses for 20 s while Local Network holds it; a Mac asked says so in 2 s.
          if answered == .localNetworkRefused, !progress.networkHeard {
            localNetworkOff = true
          }
          if answered == .otherKey {
            directory.answeredWithOtherKey(address)
          } else {
            directory.answered(address, with: answered.key)
          }
          answers[address] = answered
        case .slotFree:
          waitingForSlot = false
        }
      }
    }
    guard !Task.isCancelled else {
      return
    }
    directory.forgetAnswers(besides: progress.asked)
    let report = LookReport(directory: directory, network: heardNetwork, answers: answers)
    Log.finding.notice("\(report.line, privacy: .public)")
    lastLook = report
    looking = nil
    isLooking = false
    if let identity = again {
      again = nil
      look(as: identity)
    }
  }

  // Starts a probe of `address`, with the key it is to answer with read now, as it is chosen.
  private func start(_ address: String, as identity: Identity, in group: inout TaskGroup<Heard>) {
    let expecting = directory.expecting(at: address)
    let probe = probe
    probing += 1
    group.addTask { .answer(address, await probe(address, identity, expecting)) }
  }

  // A stopped look: nothing more starts, what is running is told to stop, and each probe still counts until it ends.
  private func stopped(_ heard: Heard, group: inout TaskGroup<Heard>) async {
    group.cancelAll()
    var heard: Heard? = heard
    while let one = heard {
      if case .answer = one {
        freeSlot()
      }
      heard = await group.next()
    }
  }

  // A probe ended: any look waiting may start another.
  private func freeSlot() {
    probing -= 1
    let waiters = slotWaiters
    slotWaiters = []
    for waiter in waiters {
      waiter.resume()
    }
  }

  // Waits until a probe ends, unless one may start now.
  private func slotFreed() async {
    guard probing >= Self.probesAtOnce else {
      return
    }
    await withCheckedContinuation { slotWaiters.append($0) }
  }
}
