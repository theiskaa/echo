import EchoWire

/// How often this Mac sends its clock probes, which of them time the picture, and when they rest. The picture's pacing
/// was tuned on a probe every 250 ms (``RoundTrip`` and ``LinkEstimate`` count four and twenty in a row as a second and
/// five seconds), so that is how often one goes. The side pace reads the least of its last four round trips, tuned on a
/// probe every 50 ms, so while this Mac sends a transfer one goes each tick, and the picture still hears every fifth.
/// Each one is answered: sent every tick all along, they were 32% of what the viewer's processor did beside a still
/// picture and 10 to 19% beside a busy one (its instructions, measured on an M5 Pro over a relayed link).
/// A viewer that says its own probes come slower, as one saving its radio on a still screen does, is sent none, unless
/// it listens to this Mac's sound, whose lease the replies keep.
enum ProbeBeat {
  /// The time between two ticks, each of which has a number and may send a probe: the fastest beat, which every session
  /// starts at, so the first tick after a transfer begins is never further off.
  static let interval = Duration.milliseconds(Int(Beat.fastest))
  /// The time between two probes while no transfer's bytes go: one that times the picture to the next.
  static let pictureInterval = interval * Int(pictureEvery)
  // One tick in this many has a probe that times the picture: 250 ms apart.
  private static let pictureEvery: UInt32 = 5
  // One tick in this many has what QUIC believes of the path logged: 10 s apart, so the state before any stall is on
  // record. A multiple of the one above, as only a tick that sends a probe logs.
  private static let healthEvery: UInt32 = 200

  /// Whether the tick of this number sends a probe, while they don't rest.
  ///
  /// - Parameters:
  ///   - id: The tick's number, counted up from 1, which its probe carries.
  ///   - sendingSide: Whether a transfer's bytes are going to the viewer.
  /// - Returns: Whether it does.
  static func probes(_ id: UInt32, sendingSide: Bool) -> Bool {
    sendingSide || timesPicture(id)
  }

  /// Whether the probe of this number times the picture too.
  ///
  /// - Parameter id: The probe's number.
  /// - Returns: Whether the picture hears it.
  static func timesPicture(_ id: UInt32) -> Bool {
    id % pictureEvery == 0
  }

  /// Whether this Mac's own probes rest: the viewer's newest beat is slower than the one every session starts at, no
  /// transfer's bytes are going to it, which this Mac's probes pace, and it hears none of this Mac's sound, whose lease
  /// its replies keep. A viewer that never said a beat probes every 50 ms, and is probed on.
  ///
  /// - Parameters:
  ///   - beat: The newest beat the viewer said, if it said one.
  ///   - sendingSide: Whether a transfer's bytes are going to the viewer.
  ///   - hearing: Whether this Mac's sound goes to the viewer.
  /// - Returns: Whether this Mac sends no probe of its own now.
  static func rests(beat: Beat?, sendingSide: Bool, hearing: Bool = false) -> Bool {
    guard let beat, !sendingSide, !hearing else {
      return false
    }
    return beat.every > Beat.fastest
  }

  /// Whether what QUIC believes of the path is logged as the probe of this number goes.
  ///
  /// - Parameter id: The probe's number.
  /// - Returns: Whether it is.
  static func logsHealth(_ id: UInt32) -> Bool {
    id % healthEvery == 0
  }
}
