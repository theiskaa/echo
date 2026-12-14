/// What one setup's sound came to here, for the log as it stops: packets that arrived, those given up as missing and
/// those that couldn't be decoded.
struct HearingTally: Sendable, Equatable {
  /// Packets of the setup that arrived while it played.
  var arrived = 0
  /// Packets given up as missing.
  var missing = 0
  /// Packets that arrived but weren't one frame of the setup's length, or the decoder failed on.
  var undecoded = 0

  /// One line for the log, with what the queue dropped and what the playout did.
  ///
  /// - Parameters:
  ///   - queue: The setup's queue.
  ///   - playout: What its playout did.
  /// - Returns: The line.
  func logLine(queue: SoundQueue, playout: PlayoutCounts) -> String {
    let ms = { (frames: Int) in frames / 48 }
    return "\(arrived) arrived, \(queue.dropped) dropped, \(missing) missing, \(undecoded) undecoded; "
      + "\(playout.underruns) underruns, \(ms(playout.concealed)) ms concealed, \(ms(playout.trimmed)) ms trimmed, "
      + "\(ms(playout.steered)) ms steered"
  }

  /// The counts so far, with what the queue dropped and where the playout stands.
  ///
  /// - Parameters:
  ///   - queue: The setup's queue.
  ///   - playout: Its playout.
  /// - Returns: The counts.
  func counts(queue: SoundQueue, playout: Playout) -> SoundCounts {
    let ms = { (frames: Int) in frames / 48 }
    var counts = SoundCounts()
    counts.waiting = ms(playout.level)
    counts.target = ms(playout.target)
    counts.arrived = arrived
    counts.underruns = playout.counts.underruns
    counts.trimmed = ms(playout.counts.trimmed)
    counts.dropped = queue.dropped
    counts.concealed = ms(playout.counts.concealed)
    return counts
  }
}
