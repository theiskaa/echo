/// How fast the shared Mac's door takes, from each address, connections that show no paired key and are never let in.
///
/// Below macOS 27 what such a connection leaves is kept for as long as Echo runs, as `EndedConnections` says and
/// weighs: the connection, and the streams it opened, at most `LinkParameters.streams`, each read to its end first.
/// Where nothing is kept, it may still open no more than those before it is let in (`DoorVisit`). So each address has
/// places for them: one whose handshake proved it came from there and that leaves without being let in, or is turned
/// away, takes one, and they come back one each ``every``. With none free, the address's next connection that shows no
/// paired key is turned away as its first stream comes, and owes nothing more. A paired key shown by a stream never
/// takes a place and is never turned away; a look opens none here, so it shows no key and takes a place whoever looks.
/// A connection whose handshake never finished proved no address, so it charges none.
///
/// Generic over the address, so the rules are tested without Network.
struct DoorPace<Address: Hashable & Sendable>: Sendable {
  // Places taken and not yet back from one address, and when the first of them began to come back.
  private struct Places {
    var taken = 0
    var since = Duration.zero
  }

  /// The places of each address. Only a connection whose handshake proved its address takes one: one that showed a key
  /// not paired, and one that showed none, as every look does. A panel asks each Mac once, or twice with its route, and
  /// a dial to pair races two routes, a handful at once; a pairing that a person takes a minute to allow keeps it
  /// dialling no faster than one a second. Thirty-two holds four panels' worth of those at once with half the places to
  /// spare.
  static var room: Int {
    32
  }

  /// How long a place stays taken. A Mac not yet paired dials again at most once a second, so one a second keeps it
  /// from running its places out, while an address that keeps at it gets one proven connection a second at most.
  static var every: Duration {
    .seconds(1)
  }

  /// The most addresses remembered. A household's Macs, iPads and iPhones each reach the shared Mac by up to three
  /// addresses (IPv4, an IPv6 /64 and Tailscale): this holds twenty of them at once, at some 50 bytes an address. Past
  /// it, the address whose places come back soonest is forgotten, which only gives it its places back early.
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

  /// A connection from `address` left without being let in: it takes a place until its turn to come back. One from an
  /// address with no place left takes none, so an address is never owed more than its places, and has them all back
  /// within `room` turns of ``every`` once it stops.
  ///
  /// - Parameters:
  ///   - address: Where it came from.
  ///   - now: The time on the clock.
  mutating func left(_ address: Address, at now: Duration) {
    if places[address] == nil, places.count >= remembered {
      forget()
    }
    var taking = places[address, default: Places()]
    let back = back(taking, at: now)
    taking.taken -= back
    taking.since = taking.taken == 0 ? now : taking.since + every * back
    taking.taken = min(taking.taken + 1, room)
    places[address] = taking
  }

  /// A connection from `address` that took a place was let in after all: the place it took is given back, unless it
  /// came back already.
  ///
  /// - Parameters:
  ///   - address: Where it came from.
  ///   - now: The time on the clock.
  mutating func gaveBack(_ address: Address, at now: Duration) {
    guard var taking = places[address] else {
      return
    }
    let back = back(taking, at: now)
    taking.taken -= back
    taking.since += every * back
    guard taking.taken > 0 else {
      places[address] = nil
      return
    }
    taking.taken -= 1
    places[address] = taking
  }

  // Makes room for one more address: the one whose places all come back soonest is forgotten, one whose places are
  // all back already first of all.
  private mutating func forget() {
    if let soonest = places.min(by: { allBack($0.value) < allBack($1.value) }) {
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
