/// What one browse of the local network heard, at any time while it ran: an advert that went before the look ended
/// still counts, as the Mac was there. This Mac's own advert is left out, and no more than ``most`` adverts are kept,
/// so a network sending many costs a look no more than that.
struct NearbyHeard {
  /// The most adverts one browse keeps: twice the Macs a look lists, so a Mac that went still counts.
  static let most = Nearby.most * 2

  /// The Macs whose adverts gave a host to dial, each host once, in the order they came.
  private(set) var macs: [FoundMac] = []
  /// Each other Mac's advert kept, by its name: the address it gives, nil for one with no host to dial.
  private(set) var adverts: [String: String?] = [:]
  /// Whether more adverts came than are kept.
  private(set) var tooMany = false
  // The addresses listed, so each is listed once.
  private var listed: Set<String> = []
  // This Mac's own host name, lowercased.
  private let own: String?

  /// Nothing heard yet.
  ///
  /// - Parameter own: This Mac's own host name, left out.
  init(skipping own: String?) {
    self.own = own?.lowercased()
  }

  /// Notes an advert heard.
  ///
  /// - Parameters:
  ///   - name: Its name.
  ///   - host: The host name it gives, if any.
  mutating func advert(_ name: String, host: String?) {
    guard own == nil || host?.lowercased() != own, adverts[name] == nil else {
      return
    }
    guard adverts.count < Self.most else {
      tooMany = true
      return
    }
    let mac = host.flatMap { FoundMac(advertised: name, host: $0) }
    adverts[name] = .some(mac?.address)
    guard let mac, !listed.contains(mac.address) else {
      return
    }
    listed.insert(mac.address)
    macs.append(mac)
  }
}
