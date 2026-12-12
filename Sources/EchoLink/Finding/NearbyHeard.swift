/// What one browse of the local network heard, at any time while it ran: an advert that went before the look ended
/// still counts, as the Mac was there, and a later one under the same name takes its place. This Mac's own advert is
/// left out, and no more than ``most`` adverts are kept, so a network sending many costs a look no more than that.
struct NearbyHeard {
  /// The most adverts one browse keeps: twice the Macs a look lists, so a Mac that went still counts.
  static let most = Nearby.most * 2

  /// Whether more adverts came than are kept.
  private(set) var tooMany = false
  // Each other Mac's advert kept, by its name: the Mac it gives, nil for one with no host to dial.
  private var heard: [String: FoundMac?] = [:]
  // The adverts' names in the order they first came.
  private var order: [String] = []
  // This Mac's own host name, lowercased.
  private let own: String?

  /// Nothing heard yet.
  ///
  /// - Parameter own: This Mac's own host name, left out.
  init(skipping own: String?) {
    self.own = own?.lowercased()
  }

  /// The Macs whose adverts gave a host to dial, each host once, in the order their adverts first came.
  var macs: [FoundMac] {
    var listed: Set<String> = []
    return order.compactMap { name in
      guard let mac = heard[name] ?? nil, listed.insert(mac.address).inserted else {
        return nil
      }
      return mac
    }
  }

  /// Each other Mac's advert kept, by its name: the address it gives, nil for one with no host to dial.
  var adverts: [String: String?] {
    heard.mapValues { $0?.address }
  }

  /// Notes an advert heard, in place of any before it under the same name.
  ///
  /// - Parameters:
  ///   - name: Its name.
  ///   - host: The host name it gives, if any.
  mutating func advert(_ name: String, host: String?) {
    guard own == nil || host?.lowercased() != own else {
      return
    }
    let mac = host.flatMap { FoundMac(advertised: name, host: $0) }
    guard heard[name] == nil else {
      heard[name] = .some(mac)
      return
    }
    guard heard.count < Self.most else {
      tooMany = true
      return
    }
    heard[name] = .some(mac)
    order.append(name)
  }
}
