/// Puts one setup's packets in order as they arrive: one of another setup or an earlier run, one that came twice, and
/// one later than its turn are dropped; one that comes before its turn waits for those before it, until ``depth``
/// packets wait or the first of them has waited ``reorderWait``, when the one missing is given up as missing. A run's
/// first packet to arrive waits for those before it too, down to its first. A quiet packet ends its run: what is
/// missing before it is given up at once, and nothing more of the run plays. A packet so far ahead that everything
/// before it would be given up starts afresh where it is, what waited dropped, as it would only play late. Nothing in
/// it grows with a gap: what waits is at most ``depth`` packets.
struct SoundQueue: Sendable {
  /// The setup whose packets are taken.
  let epoch: UInt32
  /// How many packets may wait for an earlier one.
  let depth: Int
  /// How long a packet waits for an earlier one before that one is given up.
  let reorderWait: Duration
  private var run: UInt32 = 0
  // Whether the run ended in silence, so nothing more of it plays.
  private var runEnded = false
  // The sequence whose turn it is in the run.
  private var next: UInt32 = 0
  private var waiting: [UInt32: SoundPiece] = [:]
  // When the packets waiting began to wait for one missing.
  private var waitingSince: Duration?
  /// Packets dropped: another setup's or an ended run's, a second copy, or one later than its turn.
  private(set) var dropped = 0

  /// A queue for one setup.
  ///
  /// - Parameters:
  ///   - epoch: The setup's epoch.
  ///   - depth: How many packets may wait for an earlier one, 1 or more.
  ///   - reorderWait: How long a packet waits for an earlier one.
  init(epoch: UInt32, depth: Int, reorderWait: Duration) {
    self.epoch = epoch
    self.depth = max(depth, 1)
    self.reorderWait = reorderWait
  }

  /// Takes in a packet.
  ///
  /// - Parameters:
  ///   - packet: The packet as it arrived.
  ///   - now: When it arrived.
  /// - Returns: What is ready to play now, in order: none when it waits, or was dropped.
  mutating func put(_ packet: SoundPacketArrival, at now: Duration) -> [SoundPiece] {
    guard packet.epoch == epoch, packet.run >= run, packet.run > run || !runEnded else {
      dropped += 1
      return []
    }
    if packet.run > run {
      run = packet.run
      runEnded = false
      // A run is numbered from 0: an earlier packet of it that is late is still waited for.
      next = packet.sequence <= UInt32(depth) ? 0 : packet.sequence
      waiting = [:]
      waitingSince = nil
    }
    // Before its turn (late, or a second copy) reads as far ahead, past any sequence of a run's life.
    let ahead = packet.sequence &- next
    guard ahead < UInt32(Int32.max), waiting[packet.sequence] == nil else {
      dropped += 1
      return []
    }
    var ready: [SoundPiece] = []
    // So far ahead that what is missing before it would all be given up: the run starts again here, as after a
    // silence, and what waited, older than what plays now, goes.
    if ahead > UInt32(depth) {
      dropped += waiting.count
      ready.append(.quiet)
      waiting = [:]
      next = packet.sequence
    }
    waiting[packet.sequence] = packet.piece
    if waitingSince == nil {
      waitingSince = now
    }
    ready += flush(givingUp: packet.piece == .quiet, at: now)
    return ready
  }

  /// What is ready once a missing packet has been waited for long enough.
  ///
  /// - Parameter now: The time now.
  /// - Returns: What is ready to play now, in order.
  mutating func due(at now: Duration) -> [SoundPiece] {
    guard let since = waitingSince, now - since >= reorderWait else {
      return []
    }
    return flush(givingUp: false, at: now, timedOut: true)
  }

  // Plays what is in turn, giving up the one missing while as many as may wait are waiting behind it, a quiet one
  // waits behind it, or the wait for it timed out; a later gap waits its own time.
  private mutating func flush(givingUp quiet: Bool, at now: Duration, timedOut: Bool = false) -> [SoundPiece] {
    var ready: [SoundPiece] = []
    var timedOut = timedOut
    while !waiting.isEmpty {
      if let piece = waiting.removeValue(forKey: next) {
        ready.append(piece)
        next &+= 1
        timedOut = false
        if piece == .quiet {
          runEnded = true
          waiting = [:]
        }
        continue
      }
      guard quiet || timedOut || waiting.count >= depth else {
        break
      }
      ready.append(.missing)
      next &+= 1
    }
    if waiting.isEmpty {
      waitingSince = nil
    } else if !ready.isEmpty {
      waitingSince = now
    }
    return ready
  }
}
