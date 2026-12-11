import Network
import Synchronization

extension Nearby {
  // A local network has a few Macs: more adverts than this, as a hostile network could send, are not listed.
  static let most = 32

  /// Browses for Echo's service when the list is opened, for as long as ``NearbyListening`` says: a moment, or while
  /// the browse waits on Local Network's alert, until a moment after the person answers it; never left running. Each
  /// Mac found is listed by its name, to be dialled at the host name its advert gives.
  ///
  /// - Parameter own: This Mac's own host name, left out.
  /// - Returns: The neighbourhood.
  public static func live(skipping own: String?) -> Nearby {
    Nearby {
      let start = ContinuousClock.now
      let listening = Mutex(NearbyListening())
      // Each state is logged: how a browse that Local Network access refused shows, as no call says so.
      let browser = NetworkBrowser(for: .bonjour(Advert.type, includeTxtRecord: true))
        .onStateUpdate { _, state in
          Log.link.info("The local network's browse is \(String(describing: state), privacy: .public)")
          let waits = NearbyListening.waits(in: state)
          listening.withLock { $0.browse(waits: waits, at: start.duration(to: .now)) }
        }
      let latest = Mutex<[FoundMac]>([])
      // Unstructured: the browse is stopped once the look ends and not waited for, as a browse that hasn't started,
      // such as one waiting on Local Network consent, can be slow to stop.
      let browsing = Task {
        do {
          try await browser.run { endpoints in
            let macs = endpoints.compactMap { endpoint in
              endpoint.txtRecord.dictionary[Advert.hostKey]
                .flatMap { FoundMac(advertised: endpoint.name, host: $0) }
            }
            latest.withLock { $0 = macs }
          }
        } catch {
          // Stopping the browse as the look ends ends it with an error too.
          if !Task.isCancelled {
            Log.link.error("The local network wasn't browsed: \(String(describing: error), privacy: .public)")
          }
        }
      }
      // The end is read again each time it comes, as a browse that waited may have got under way meanwhile; a look
      // stopped ends at once.
      while true {
        let now = start.duration(to: .now)
        let end = listening.withLock { $0.end(at: now) }
        guard end > now else {
          break
        }
        do {
          try await Task.sleep(until: start + end, clock: .continuous)
        } catch {
          break
        }
      }
      browsing.cancel()
      return others(latest.withLock { $0 }, skipping: own)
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
