/// How fast the shared Mac's door takes, from each address, the connections it never lets in.
///
/// What such a connection leaves is kept for as long as Echo runs, as `EndedConnections` says: the connection, about
/// 6 KB, and the streams it opened, at most `LinkParameters.streams` of about 15 KB each (loopback, macOS 27). So each
/// address has places for them: a connection from it that leaves without being let in, or is turned away while it
/// waits, takes one, and they come back one each ``every``. With none free, the address's next connection is turned
/// away before its handshake, which leaves the connection alone. A connection that is let in costs its address nothing,
/// and no address takes another's places, so a paired Mac is never slowed by a crowd from somewhere else.
///
/// Generic over the address, so the rules are tested without Network.
struct DoorPace<Address: Hashable & Sendable>: Sendable {
  // Places taken and not yet back from one address, and when the first of them began to come back.
  private struct Places {
    var taken = 0
    var since = Duration.zero
  }

  /// The places of each address. One viewer's panel asks each Mac once, or twice with its route, and a dial races
  /// two addresses; none of those is let in, nor is a probe from a Mac of another version, and each waits at the door
  /// until a newer connection turns it away (`LinkListener`): four doors' worth (`Doorway.room`) of these from one Mac
  /// at once fit.
  static var room: Int {
    32
  }

  /// How long a place stays taken. A viewer whose link went silent dials a standby once a second at most, and a standby
  /// it then doesn't need is never let in: a place a second keeps one viewer on the worst link from ever running its
  /// places out.
  static var every: Duration {
    .seconds(1)
  }

  /// The most addresses remembered. A household's Macs, iPads and iPhones each reach the shared Mac by up to three
  /// addresses (IPv4, IPv6 and Tailscale): this holds twenty of them at once, at some 50 bytes an address. Past it, the
  /// address whose places come back soonest is forgotten, which only gives it its places back early.
  static var remembered: Int {
    64
  }

  private let room: Int
  private let every: Duration
  private let remembered: Int
  private var places: [Address: Places] = [:]

  /// A door with every place free.
  ///
  /// - Parameters:
  ///   - room: The places of each address.
  ///   - every: How long a place stays taken.
  ///   - remembered: The most addresses remembered.
  init(room: Int = Self.room, every: Duration = Self.every, remembered: Int = Self.remembered) {
    self.room = room
    self.every = every
    self.remembered = remembered
  }

  /// The places free now for one address: how many of its connections may still leave without being let in.
  ///
  /// - Parameters:
  ///   - address: The address.
  ///   - now: The time on the clock every call here is given.
  /// - Returns: The places, never under none.
  func free(for address: Address, at now: Duration) -> Int {
    guard let places = places[address] else {
      return room
    }
    return max(0, room - places.taken + back(places, at: now))
  }

  /// A connection from `address` left without being let in: it takes a place until its turn to come back.
  ///
  /// - Parameters:
  ///   - address: Where it came from.
  ///   - now: The time on the clock.
  mutating func left(_ address: Address, at now: Duration) {
    if places[address] == nil, places.count >= remembered {
      forget(at: now)
    }
    var taking = places[address, default: Places()]
    let back = back(taking, at: now)
    taking.taken -= back
    taking.since = taking.taken == 0 ? now : taking.since + every * back
    taking.taken += 1
    places[address] = taking
  }

  // Makes room for one more address: those whose places are all back go first, as they cost nothing to forget; with
  // none, the one whose places all come back soonest.
  private mutating func forget(at now: Duration) {
    places = places.filter { back($0.value, at: now) < $0.value.taken }
    let soonest = places.min { allBack($0.value) < allBack($1.value) }
    if places.count >= remembered, let soonest {
      places[soonest.key] = nil
    }
  }

  // The places that came back since the first of those taken began to.
  private func back(_ places: Places, at now: Duration) -> Int {
    min(places.taken, max(0, Int((now - places.since) / every)))
  }

  // When every place taken is back.
  private func allBack(_ places: Places) -> Duration {
    places.since + every * places.taken
  }
}
