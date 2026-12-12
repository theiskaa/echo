/// What one browse of the local network heard, at any time while it ran: an advert that went before the look ended
/// still counts, as the Mac was there. This Mac's own advert is left out.
struct NearbyHeard {
  /// The Macs whose adverts gave a host to dial, each host once, in the order they came.
  private(set) var macs: [FoundMac] = []
  // The other Macs' adverts by their names, also those with no host to dial.
  private var names: Set<String> = []
  // This Mac's own host name, lowercased.
  private let own: String?

  /// Nothing heard yet.
  ///
  /// - Parameter own: This Mac's own host name, left out.
  init(skipping own: String?) {
    self.own = own?.lowercased()
  }

  /// The other Macs' adverts heard, also those with no host to dial.
  var adverts: Int {
    names.count
  }

  /// Notes an advert heard.
  ///
  /// - Parameters:
  ///   - name: Its name.
  ///   - host: The host name it gives, if any.
  mutating func advert(_ name: String, host: String?) {
    guard own == nil || host?.lowercased() != own else {
      return
    }
    names.insert(name)
    guard let mac = host.flatMap({ FoundMac(advertised: name, host: $0) }),
      !macs.contains(where: { $0.address == mac.address })
    else {
      return
    }
    macs.append(mac)
  }
}
