import EchoWire

/// Gathers a connection's session lanes as they arrive, in any order, and holds every one open until the session they
/// make has ended. Generic over the stream, so its rules are tested without a connection.
actor LaneArrivals<Stream: Sendable> {
  private var streams: [Lane: Stream] = [:]
  private var finished = false
  /// Whether all three lanes came, so a session was handed them.
  private(set) var completed = false
  private var waiting: [CheckedContinuation<Void, Never>] = []

  /// Adds a session lane's stream.
  ///
  /// - Returns: The three lanes' streams once this one completes them; nil before that, for a lane that came twice, or
  ///   for one that came after the connection was given up.
  func add(_ stream: Stream, as lane: Lane) -> (control: Stream, input: Stream, video: Stream)? {
    guard !finished, streams[lane] == nil else {
      return nil
    }
    streams[lane] = stream
    guard let control = streams[.control], let input = streams[.input], let video = streams[.video] else {
      return nil
    }
    completed = true
    return (control, input, video)
  }

  /// The time a connection has to open its lanes is up: one that hasn't opened all three is given up.
  ///
  /// - Returns: Whether it was given up.
  func timeUp() -> Bool {
    guard !completed else {
      return false
    }
    finish()
    return true
  }

  /// Returns once ``finish()`` has been called.
  func untilFinished() async {
    guard !finished else {
      return
    }
    await withCheckedContinuation { waiting.append($0) }
  }

  /// Ends the session: every stream held open is let go.
  func finish() {
    finished = true
    streams.removeAll()
    for continuation in waiting {
      continuation.resume()
    }
    waiting.removeAll()
  }
}
