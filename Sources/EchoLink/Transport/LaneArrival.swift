/// What became of a session lane's stream as it arrived (`LaneArrivals`).
enum LaneArrival<Stream: Sendable>: Sendable {
  /// Held until the other lanes come.
  case waiting
  /// The last of the three: the session's lanes.
  case complete(control: Stream, input: Stream, video: Stream)
  /// A lane that came twice, or after the connection was given up: no session reads it.
  case refused
}

extension LaneArrival: Equatable where Stream: Equatable {}
