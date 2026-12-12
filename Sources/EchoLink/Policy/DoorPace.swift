/// How fast the shared Mac's door takes Macs it never lets in.
///
/// What such a Mac leaves is kept for as long as Echo runs, as `EndedConnections` says: its connection, about 6 KB,
/// and the streams it opened, at most `LinkParameters.streams` of about 15 KB each (loopback, macOS 27). So the door
/// has places for them: a connection that leaves without being let in, or is turned away, takes one, and they come
/// back one each ``every``. With none free the listener takes no connection, and Network holds those arriving until
/// one is. A Mac that is let in costs the door nothing, and a crowd that never is gets in no faster than one each
/// ``every`` once the places are gone, where it got in as fast as its handshakes ended.
struct DoorPace: Equatable, Sendable {
  /// The places. A panel that opens asks each Mac once, or twice with its route, a dial races two addresses, and none
  /// of those is let in: four doorways' worth leave at once before a place is missed.
  static let room = 32
  /// How long a place stays taken. A viewer whose link went silent dials a standby once a second at most, and a
  /// standby it then doesn't need is never let in: a place a second keeps one viewer on the worst link from ever
  /// running the door out.
  static let every = Duration.seconds(1)

  private let room: Int
  private let every: Duration
  // Places taken and not yet back, and when the first of them began to come back.
  private var taken = 0
  private var since = Duration.zero

  /// A door with every place free.
  ///
  /// - Parameters:
  ///   - room: Its places.
  ///   - every: How long a place stays taken.
  init(room: Int = DoorPace.room, every: Duration = DoorPace.every) {
    self.room = room
    self.every = every
  }

  /// The places free now: how many connections the listener may take.
  ///
  /// - Parameter now: The time on the clock every call here is given.
  /// - Returns: The places, never under none.
  func free(at now: Duration) -> Int {
    max(0, room - taken + back(at: now))
  }

  /// How long until the door, with no place free, has one.
  ///
  /// - Parameter now: The time on the clock.
  /// - Returns: The wait; nil while a place is free.
  func wait(at now: Duration) -> Duration? {
    guard free(at: now) == 0 else {
      return nil
    }
    return since + every * (taken - room + 1) - now
  }

  /// A connection left without being let in: it takes a place until its turn to come back.
  ///
  /// - Parameter now: The time on the clock.
  mutating func left(at now: Duration) {
    let back = back(at: now)
    taken -= back
    since = taken == 0 ? now : since + every * back
    taken += 1
  }

  // The places that came back since the first of those taken began to.
  private func back(at now: Duration) -> Int {
    min(taken, max(0, Int((now - since) / every)))
  }
}
