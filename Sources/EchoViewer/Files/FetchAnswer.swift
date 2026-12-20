import EchoWire

/// The other Mac's first answer to a fetch, unless the person cancelled first or it didn't come in time.
enum FetchAnswer {
  /// It answered, or ended its side with nothing.
  case message(FileMessage?)
  /// The person cancelled first.
  case cancelled
  /// It didn't answer in the time it is given.
  case late
  /// The stream failed.
  case dropped
}
