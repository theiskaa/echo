import EchoWire

/// How often this Mac sends its clock probes, which of them time the picture, and when they rest. The side pace reads
/// the least of its last four round trips, tuned on the viewer's probe every 50 ms, so this Mac sends one as often to
/// pace what it sends. The picture's pacing was tuned on a probe every 250 ms (``RoundTrip`` and ``LinkEstimate`` count
/// four and twenty in a row as a second and five seconds), so it hears every fifth. A viewer that says its own probes
/// come slower, as one saving its radio on a still screen does, is sent none: this Mac's would wake that radio twenty
/// times a second, unless it listens to this Mac's sound, whose lease the replies keep.
enum ProbeBeat {
  /// The time between two probes: the fastest beat, which every session starts at.
  static let interval = Duration.milliseconds(Int(Beat.fastest))
  // One probe in this many times the picture: 250 ms apart.
  private static let pictureEvery: UInt32 = 5
  // One probe in this many has what QUIC believes of the path logged: 10 s apart, so the state before any stall is on
  // record.
  private static let healthEvery: UInt32 = 200

  /// Whether the probe of this number times the picture too.
  ///
  /// - Parameter id: The probe's number, counted up from 1.
  /// - Returns: Whether the picture hears it.
  static func timesPicture(_ id: UInt32) -> Bool {
    id % pictureEvery == 0
  }

  /// Whether this Mac's own probes rest: the viewer's newest beat is slower than the one every session starts at, no
  /// transfer's bytes are going to it, which this Mac's probes pace, and it hears none of this Mac's sound, whose lease
  /// its replies keep. A viewer that never said a beat probes every 50 ms, and is probed as often.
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
  /// - Parameter id: The probe's number, counted up from 1.
  /// - Returns: Whether it is.
  static func logsHealth(_ id: UInt32) -> Bool {
    id % healthEvery == 0
  }
}
