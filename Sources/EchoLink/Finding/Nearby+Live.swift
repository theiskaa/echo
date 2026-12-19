import Network
import Synchronization

extension Nearby {
  // A local network has a few Macs: more adverts than this, as a hostile network could send, are not listed.
  static let most = 32

  /// Browses for Echo's service when the list is opened, for as long as ``NearbyListening`` says: a moment, or on the
  /// first look since launch, while the browse waits on Local Network's alert, until a moment after the person answers
  /// it; never left running. Each Mac whose advert came at any time in the look is listed by its name, to be dialled at
  /// the host name its advert gives, also one whose advert went before the look ended; the look says each advert it
  /// heard, at most ``NearbyHeard/most``, and how its browse went: under way, held by Local Network, or failed. The
  /// look's time is counted on the system's clock.
  ///
  /// - Parameter own: This Mac's own host name, left out.
  /// - Returns: The neighbourhood.
  public static func live(skipping own: String?) -> Nearby {
    live(skipping: own, clock: ContinuousClock())
  }

  /// The neighbourhood as ``live(skipping:)`` browses it, each look's time counted on `clock`.
  ///
  /// - Parameters:
  ///   - own: This Mac's own host name, left out.
  ///   - clock: The clock.
  /// - Returns: The neighbourhood.
  public static func live(skipping own: String?, clock: some Clock<Duration>) -> Nearby {
    // Whether a look has ended since launch, so the next one isn't the first.
    let looked = Atomic(false)
    return Nearby {
      let start = clock.now
      let elapsed: @Sendable () -> Duration = { start.duration(to: clock.now) }
      let isFirst = !looked.load(ordering: .relaxed)
      let listening = Mutex(NearbyListening(isFirst: isFirst))
      let browse = Mutex(NearbyLook.Browse.starting)
      // Each state is logged: how a browse that Local Network access refused shows, as no call says so.
      let browser = NetworkBrowser(for: .bonjour(Advert.type, includeTxtRecord: true))
        .onStateUpdate { _, state in
          Log.link.info("The local network's browse is \(String(describing: state), privacy: .public)")
          let waits = NearbyListening.waits(in: state)
          let now = elapsed()
          listening.withLock { $0.browse(waits: waits, at: now) }
          browse.withLock { $0 = $0.after(state, at: now, isFirst: isFirst) }
        }
      let heard = Mutex(NearbyHeard(skipping: own))
      // Unstructured: the browse is stopped once the look ends and not waited for, as a browse that hasn't started,
      // such as one waiting on Local Network consent, can be slow to stop.
      let browsing = Task {
        do {
          try await browser.run { endpoints in
            heard.withLock { heard in
              for endpoint in endpoints {
                heard.advert(endpoint.name, host: endpoint.txtRecord.dictionary[Advert.hostKey])
              }
            }
          }
        } catch {
          // Stopping the browse as the look ends ends it with an error too.
          if !Task.isCancelled {
            Log.link.error("The local network wasn't browsed: \(String(describing: error), privacy: .public)")
          }
        }
      }
      await NearbyListening.wait(
        end: { now in listening.withLock { $0.end(at: now) } },
        now: elapsed,
        pause: { try await clock.sleep(until: start.advanced(by: $0), tolerance: nil) }
      )
      looked.store(true, ordering: .relaxed)
      browsing.cancel()
      let (macs, adverts, tooMany) = heard.withLock { ($0.macs, Array($0.adverts.values), $0.tooMany) }
      return NearbyLook(
        macs: others(macs, skipping: own),
        browse: browse.withLock { $0 },
        adverts: adverts,
        tooMany: tooMany
      )
    }
  }

  /// The Macs found, without this one, at most ``most``: host names are compared without regard to case, as
  /// Bonjour's are.
  ///
  /// - Parameters:
  ///   - macs: The Macs found.
  ///   - own: This Mac's own host name, such as `Home.local`.
  /// - Returns: The other Macs.
  static func others(_ macs: [FoundMac], skipping own: String?) -> [FoundMac] {
    let own = own?.lowercased()
    return Array(
      macs.filter { $0.address != own }
        .prefix(most)
    )
  }
}
