import EchoWire

/// How a transfer ended, as the Mac that started it saw it.
public enum FileEnd: Sendable, Equatable {
  /// It arrived, and this became of it.
  case landed(FileLanding)
  /// The other Mac wouldn't take it, or wouldn't take it up again, and nothing more was sent.
  case refused(FileRefusal)
  /// Either Mac ended it, the person here by cancelling or the other Mac by a failure; items kept before it ended may
  /// stay kept.
  case failed(FileFailure)
  /// The stream ended after the other Mac took it and before its last word, as when the link drops: it may be taken
  /// up again where it stopped.
  case cut
  /// Everything went, and the word that it was whole went or may have, but the other Mac never said what became of it
  /// before the stream ended or it was quiet too long: it may have landed. Taken up again, it is told where it stands.
  case unanswered
  /// The connection, or the stream, ended before the other Mac took it.
  case dropped
  /// The other Mac didn't let the transfer start in time.
  case notOpened
  /// Files dropped on the picture never went, as another of the other Mac's displays came on screen before their turn:
  /// the place they were let go at is no longer the one shown.
  case displayChanged
  /// Files sent only to be kept never went, as the other Mac doesn't keep files sent so and would have placed them.
  case notKept
  /// Files to be placed never went, as Echo didn't control the other Mac as they were to go: control couldn't be taken
  /// for them, or was given back meanwhile.
  case notControlled

  /// Whether the other Mac took it and its stream ended before its last word, which a later stream may take up.
  public var mayBeTakenUp: Bool {
    self == .cut || self == .unanswered
  }

  /// How it ended, for the log: a fixed word for each, never a file's name.
  package var logged: String {
    switch self {
    case .landed(let landing): "landed, \(landing.outcome)"
    case .refused(let refusal): "refused, \(refusal)"
    case .failed(let failure): "failed, \(failure)"
    case .cut: "cut"
    case .unanswered: "unanswered"
    case .dropped: "dropped"
    case .notOpened: "not opened"
    case .displayChanged: "display changed"
    case .notKept: "not kept"
    case .notControlled: "not controlled"
    }
  }
}
