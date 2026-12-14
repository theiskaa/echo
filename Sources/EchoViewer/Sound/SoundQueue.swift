/// Puts one setup's packets in order as they arrive: one of another setup or an earlier run, one that came twice, and
/// one later than its turn are dropped; one that comes before its turn waits for those before it, until ``depth``
/// packets wait, when the one missing is given up as missing. A quiet packet gives up at once what is missing before
/// it, as nothing comes after it to move the queue on, so what waits never waits past the stretch of sound it belongs
/// to. A new run starts afresh where it arrives, and so does one that jumped further ahead than that. Nothing in it
/// grows with a gap: what waits is at most ``depth`` packets.
struct SoundQueue: Sendable {
  /// The setup whose packets are taken.
  let epoch: UInt32
  /// How many packets may wait for an earlier one.
  let depth: Int
  private var run: UInt32 = 0
  // The sequence whose turn it is in the run.
  private var next: UInt32 = 0
  private var waiting: [UInt32: SoundPiece] = [:]

  /// A queue for one setup.
  ///
  /// - Parameters:
  ///   - epoch: The setup's epoch.
  ///   - depth: How many packets may wait for an earlier one, 1 or more.
  init(epoch: UInt32, depth: Int) {
    self.epoch = epoch
    self.depth = max(depth, 1)
  }

  /// Takes in a packet.
  ///
  /// - Parameter packet: The packet as it arrived.
  /// - Returns: What is ready to play now, in order: none when it waits, or was dropped.
  mutating func put(_ packet: SoundPacketArrival) -> [SoundPiece] {
    guard packet.epoch == epoch, packet.run >= run else {
      return []
    }
    if packet.run > run {
      run = packet.run
      next = packet.sequence
      waiting = [:]
    }
    // Before its turn (late, or a second copy) reads as far ahead, past any sequence of a run's life.
    let ahead = packet.sequence &- next
    guard ahead < UInt32(Int32.max), waiting[packet.sequence] == nil else {
      return []
    }
    var ready: [SoundPiece] = []
    // So far ahead that what is missing before it would all be given up: what waits plays, and the run starts again
    // here, as after a silence, with nothing made for what was skipped.
    if ahead > UInt32(depth) {
      ready = waiting.keys
        .sorted { $0 &- next < $1 &- next }
        .compactMap { waiting[$0] }
      ready.append(.quiet)
      waiting = [:]
      next = packet.sequence
    }
    waiting[packet.sequence] = packet.piece
    let quietAt = packet.piece == .quiet ? packet.sequence : nil
    while let piece = waiting.removeValue(forKey: next) ?? giveUp(before: quietAt) {
      ready.append(piece)
      next &+= 1
    }
    return ready
  }

  // The packet whose turn it is, given up as missing once as many as may wait are waiting behind it, or a quiet one
  // that arrived is.
  private func giveUp(before quietAt: UInt32?) -> SoundPiece? {
    let quietWaits = quietAt.map { waiting[$0] != nil } ?? false
    return waiting.count >= depth || quietWaits ? .missing : nil
  }
}
