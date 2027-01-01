extension MacDirectory {
  /// The list of Macs: the paired Macs this one opens, always, then any other Mac found once it answers as sharing,
  /// so a tailnet's phones, servers and other devices never crowd it. One that a visit then found nobody at keeps its
  /// row, where the visit says so, until a look asks it again. A Mac only remembered as one that opens this one has no
  /// row of its own, so it is listed as found. A paired Mac answering at its own address with another key keeps its
  /// row and says so: opening it then explains, where a "Sharing is off" would be a dead end.
  public var listed: [ListedMac] {
    var hosts: [String: String] = [:]
    let found = found(hosts: &hosts)
    let opened = opened(in: found, hosts: &hosts)
    return opened + others(besides: opened, in: found)
  }

  /// The Macs found that are neither opened as paired nor allowed to open this one, as the key each answered with says;
  /// one a visit found nobody at has none to say it, so it counts as not paired.
  ///
  /// - Parameter listed: The Macs this directory lists (``listed``), as the draw already read them, so they are listed
  ///   once.
  /// - Returns: Those not paired, in the order listed.
  public func unpaired(in listed: [ListedMac]) -> [ListedMac] {
    let allowedHere = paired.filter(\.mayConnectHere)
    let allowed = Set(allowedHere.map(\.key))
    return listed.filter { mac in
      guard mac.pairedKey == nil else {
        return false
      }
      guard let key = mac.address.flatMap({ key(at: $0) }) else {
        return true
      }
      return !allowed.contains(key)
    }
  }

  // Each paired Mac at the address it answers at. One whose address another paired Mac now answers at, or that would
  // share a row with one listed before it, isn't there: its row says so, under an identity of its own, and can't be
  // opened, so no click on one Mac's row dials another.
  private func opened(in found: [FoundMac], hosts: inout [String: String]) -> [ListedMac] {
    #if DEBUG
      MacListings.counting?.add()
    #endif
    let pairedKeys = Set(paired.map(\.key))
    var listed: Set<String> = []
    return paired.compactMap { mac in
      mac.address.map { address in
        // An address that answered with its key, found or where it was opened, wins over any other it was found or
        // kept at, which may be long gone or not answer.
        let candidates = found.map(\.address) + [address]
        let verified = candidates.first { key(at: $0) == mac.key }
        let atVerified = found.first { $0.address == verified }
        let seen = atVerified ?? found.first { same(mac, $0, hosts: &hosts) } ?? found.first { $0.address == address }
        // Else where it was found, when that is known to be online.
        let near = verified ?? (seen?.online == true ? seen?.address : nil) ?? address
        let shown = reached(mac, near: near)
        let answered = key(at: shown)
        // An advert can outlast its Mac, asleep or gone: once nobody answers, it says no more that the Mac is there.
        let isAdvertAlone = isSharing(shown) == false && onNetwork.contains { $0.address == seen?.address }
        let saidOnline = isAdvertAlone ? nil : seen?.online
        let elsewhere = answered.map { $0 != mac.key && pairedKeys.contains($0) } ?? false
        guard !elsewhere, listed.insert(shown).inserted else {
          let away = "away " + mac.key.bytes.base64EncodedString()
          return ListedMac(
            id: away,
            name: mac.name,
            address: nil,
            online: false,
            sharing: nil,
            otherKey: false,
            pairedKey: mac.key,
            device: mac.device
          )
        }
        return ListedMac(
          id: shown,
          name: mac.name,
          address: shown,
          // The address shown answering with its key is online, whatever a list of the same name says.
          online: answered == mac.key ? true : saidOnline,
          sharing: isSharing(shown),
          otherKey: answered.map { $0 != mac.key } ?? answeredWithOtherKey(at: shown),
          pairedKey: mac.key,
          device: mac.device
        )
      }
    }
  }

  // Where a paired Mac answers: at `address`, where it was found or opened, unless only its route answered with its
  // key, as a Mac away from this network does.
  private func reached(_ mac: PairedMac, near address: String) -> String {
    guard key(at: address) != mac.key, let route = ReachOrder.route(mac.routes), key(at: route) == mac.key else {
      return address
    }
    return route
  }

  private func others(besides opened: [ListedMac], in found: [FoundMac]) -> [ListedMac] {
    let listed = Set(opened.map(\.id))
    let pinned = paired.filter { $0.address != nil }
    // Heard first: a Mac that shares has told its key, which alone says whether it is paired, so an address is parsed
    // only for one a visit found nobody at.
    return found.filter { mac in
      let heard = isSharing(mac.address) == true || silent.contains(mac.address)
      return heard && !listed.contains(mac.address) && !pinned.contains { same($0, mac) }
    }
    .map { mac in
      // A device remembered here by the key it answered with keeps the kind it said it is, though it isn't opened.
      let answered = key(at: mac.address)
      let remembered = paired.first { $0.key == answered }
      return ListedMac(
        id: mac.address,
        name: mac.name,
        address: mac.address,
        // A look can hear the advert again before it asks the Mac a visit found nobody at.
        online: silent.contains(mac.address) ? nil : mac.online,
        sharing: isSharing(mac.address),
        otherKey: false,
        device: remembered?.device
      )
    }
  }
}
