import EchoWire

/// Every Mac this one is paired with, at most one per key.
public struct PairedMacs: Equatable, Sendable, Codable {
  /// The Macs, in the order they were paired.
  public private(set) var macs: [PairedMac]

  /// Creates the list.
  public init(_ macs: [PairedMac] = []) {
    self.macs = macs
  }

  /// The Mac with this key, if it is paired.
  ///
  /// - Parameter key: A key's hash from a connection.
  /// - Returns: The Mac, or nil.
  public func mac(with key: KeyHash) -> PairedMac? {
    macs.first { $0.key == key }
  }

  /// The Mac of another key that this one opens where a scanned invite says its Mac is: at its host, whatever the
  /// case, or at its route. Pairing by the invite would take that address from it, so a code alone never does.
  ///
  /// - Parameter invite: The invite scanned.
  /// - Returns: The Mac whose place it would take, or nil.
  public func other(at invite: Invite) -> PairedMac? {
    macs.first { mac in
      guard mac.key != invite.keyHash, let address = mac.address else {
        return false
      }
      return address.lowercased() == invite.host?.lowercased() || invite.route?.matches(address) == true
    }
  }

  /// Adds a Mac, replacing one with the same key. What is already known stays: an address when the new one has
  /// none, leave to connect here, the person's answer to whether it may hear this Mac when the new one has none, leave
  /// to unlock this Mac while it may still control it, the
  /// kind of device it said it is when the new one says none, and its routes, which only the Mac itself changes. An
  /// address belongs to one Mac, however it is written: another Mac stored there loses it, and goes if nothing is left.
  public mutating func remember(_ mac: PairedMac) {
    if let address = mac.address {
      for other in macs where other.key != mac.key && other.address.map({ TailnetRoute.isSame($0, address) }) == true {
        stopOpening(other.key)
      }
    }
    if let index = macs.firstIndex(where: { $0.key == mac.key }) {
      let known = macs[index]
      macs[index] = mac
      macs[index].address = mac.address ?? known.address
      macs[index].mayConnectHere = mac.mayConnectHere || known.mayConnectHere
      macs[index].routes = known.routes
      // Leave to control and to unlock is the person here's to give: an approval here says both, as just chosen; a
      // Mac that only connected there keeps what it had here.
      macs[index].mayControl = mac.mayConnectHere ? mac.mayControl : known.mayControl
      macs[index].mayHear = mac.mayHear ?? known.mayHear
      macs[index].mayUnlock = (mac.mayConnectHere ? mac.mayUnlock : known.mayUnlock) && macs[index].mayControl
      macs[index].device = mac.device ?? known.device
    } else {
      var mac = mac
      mac.mayUnlock = mac.mayUnlock && mac.mayConnectHere && mac.mayControl
      macs.append(mac)
    }
  }

  /// The Mac with this key may no longer open this one without asking, nor control it, nor hear it, nor unlock it;
  /// paired again, it is asked again, and never unlocks this Mac until the person here allows it again. This Mac's own
  /// pairing with it, to open it, stays; a Mac with nothing left is removed.
  ///
  /// - Parameter key: Its key's hash.
  public mutating func stopAllowing(_ key: KeyHash) {
    change(key) { mac in
      mac.mayConnectHere = false
      mac.mayControl = false
      mac.mayHear = nil
      mac.mayUnlock = false
    }
  }

  /// The person here chose whether the Mac with this key may control this Mac, or only watch it, connected here; one
  /// that may not can't unlock this Mac either, until the person allows that again. Nothing changes for a key that may
  /// not connect here.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  public mutating func letControl(_ key: KeyHash, _ allows: Bool) {
    change(key) { mac in
      if mac.mayConnectHere {
        mac.mayControl = allows
        mac.mayUnlock = mac.mayUnlock && allows
      }
    }
  }

  /// The person here chose whether the Mac with this key may unlock this Mac from its lock screen; it may only while
  /// it may connect here and control this Mac, and nothing changes for any other key.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  public mutating func letUnlock(_ key: KeyHash, _ allows: Bool) {
    change(key) { mac in
      if mac.mayConnectHere, mac.mayControl || !allows {
        mac.mayUnlock = allows
      }
    }
  }

  /// The person here answered whether the Mac with this key may hear this Mac, connected here; nothing changes for a
  /// key that may not connect here.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  public mutating func letHear(_ key: KeyHash, _ allows: Bool) {
    change(key) { mac in
      if mac.mayConnectHere {
        mac.mayHear = allows
      }
    }
  }

  /// This Mac no longer opens the Mac with this key at its address, as for a Mac whose Echo was installed again:
  /// opening that address then pairs with the new key. Its leave to open this one stays, and its key stays known as
  /// one the person verified, so a Mac that still allows this one opens again without a code; a Mac with nothing left
  /// is removed.
  ///
  /// - Parameter key: Its key's hash.
  public mutating func stopOpening(_ key: KeyHash) {
    change(key) { $0.address = nil }
  }

  /// The Mac with this key said these are its routes now, in place of those it said before; nothing changes for a key
  /// not paired.
  ///
  /// - Parameters:
  ///   - routes: Its routes; none clears them.
  ///   - key: Its key's hash.
  public mutating func keepRoutes(_ routes: [TailnetRoute], for key: KeyHash) {
    change(key) { $0.routes = routes }
  }

  /// The Mac with this key said it goes by `name` and is this kind of device, as its hello here said; nothing changes
  /// for a key not paired.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - hello: What it said.
  public mutating func heard(_ key: KeyHash, _ hello: Hello) {
    change(key) { mac in
      mac.name = hello.name
      mac.device = hello.device
    }
  }

  private mutating func change(_ key: KeyHash, _ apply: (inout PairedMac) -> Void) {
    guard let index = macs.firstIndex(where: { $0.key == key }) else {
      return
    }
    apply(&macs[index])
    if macs[index].address == nil, !macs[index].mayConnectHere {
      macs.remove(at: index)
    }
  }
}
