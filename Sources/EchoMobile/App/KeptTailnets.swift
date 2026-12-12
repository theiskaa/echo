import EchoLink
import EchoWire
import Foundation

/// The Macs on each paired Mac's tailnet as that Mac last handed them over, by its key, with when: what an iPhone or
/// iPad, which can't read Tailscale itself, asks as its tailnet. Nothing in it is trusted: each Mac is asked as any Mac
/// found, and one read back with a name or an address that no list could carry, as outside Tailscale's ranges, is
/// left out. A list is asked for two weeks after it came: each visit to its Mac brings it again, so one older is from
/// a Mac not opened in that long, whose tailnet may have changed since, its Macs gone or the person on another
/// account, and an address there may now be another device's, which would see this device's key and name.
nonisolated struct KeptTailnets: Codable, Equatable, Sendable {
  /// One Mac as kept: its name and its address in the tailnet.
  struct Mac: Codable, Equatable, Sendable {
    let name: String
    let address: String
  }

  /// One paired Mac's list, and when it came.
  struct Kept: Codable, Equatable, Sendable {
    let macs: [Mac]
    let heard: Date
  }

  // Seconds in a minute, as the log says how old the newest list is.
  private static let minute: Double = 60
  // How long a list is asked after it came.
  private static let kept: TimeInterval = 14 * 24 * 60 * minute

  // Each paired Mac's list, by its key in base64.
  private var lists: [String: Kept] = [:]

  /// Keeps the list a paired Mac handed over, in place of the one it gave before.
  ///
  /// - Parameters:
  ///   - macs: The Macs on its tailnet.
  ///   - key: The paired Mac's key.
  ///   - now: When it came.
  mutating func heard(_ macs: [TailnetMac], from key: KeyHash, at now: Date) {
    let kept = macs.map { Mac(name: $0.name, address: $0.route.address) }
    lists[Self.id(key)] = Kept(macs: kept, heard: now)
  }

  /// Lets go of the lists of Macs no longer paired, as a Mac forgotten takes its list with it, and of those two weeks
  /// old, so nothing is kept that is no longer asked; a list said to come later than now, as after the clock was set
  /// back, is taken as come now.
  ///
  /// - Parameters:
  ///   - keys: The keys of the Macs paired now.
  ///   - now: The time now.
  mutating func keep(only keys: [KeyHash], at now: Date) {
    let paired = Set(keys.map(Self.id))
    lists = lists.filter { paired.contains($0.key) }
      .mapValues { Kept(macs: $0.macs, heard: min($0.heard, now)) }
      .filter { now.timeIntervalSince($0.value.heard) < Self.kept }
  }

  /// The tailnet's Macs: every list's that came within two weeks, the newest list first, each address once, at most
  /// ``TailnetMacs/most``. None says it is online: a list may be days old.
  ///
  /// - Parameter now: The time now.
  /// - Returns: The Macs.
  func macs(at now: Date) -> [FoundMac] {
    let newest = fresh(at: now)
      .sorted { min($0.heard, now) > min($1.heard, now) }
    var seen: Set<String> = []
    let all = newest.flatMap(\.macs)
      .filter { mac in
        let route = TailnetRoute.address(mac.address)
        let carried = route.flatMap { TailnetMac(name: mac.name, route: $0) }
        return carried != nil && seen.insert(mac.address).inserted
      }
      .prefix(TailnetMacs.most)
    return all.map { FoundMac(name: $0.name, address: $0.address, online: nil) }
  }

  /// The lists still asked as the finding log says them, never a name or an address: how many Macs, from how many
  /// paired Macs, and how long since the newest came.
  ///
  /// - Parameter now: The time now.
  /// - Returns: "5 from 1 Mac, the newest 12 min ago", or "none".
  func line(at now: Date) -> String {
    let fresh = fresh(at: now)
    let times = fresh.map { min($0.heard, now) }
    guard let newest = times.max() else {
      return "none"
    }
    let minutes = Int(now.timeIntervalSince(newest) / Self.minute)
    let count = macs(at: now).count
    return "\(count) from \(fresh.count) Mac\(fresh.count == 1 ? "" : "s"), the newest \(minutes) min ago"
  }

  // The lists that came within two weeks of `now`, one said to come later taken as come now.
  private func fresh(at now: Date) -> [Kept] {
    lists.values.filter { now.timeIntervalSince(min($0.heard, now)) < Self.kept }
  }

  private static func id(_ key: KeyHash) -> String {
    key.bytes.base64EncodedString()
  }
}
