import EchoLink
import EchoWire

/// What becomes of a transfer once its stream ended. One the other Mac took and the link cut is kept, to be taken up on
/// the next session, or at once on the same one if it still stands, but only once there, so a Mac that keeps ending
/// streams can't make this one loop; one the other Mac says it no longer holds goes again from the start, now or on
/// the next session, unless it may have landed already, which ends without word of how it went, as it does when its
/// taking up couldn't open on a session that goes on; one taken up that met no answer is kept to be taken up again, as
/// the other Mac may still be placing it, and one sent again then would land twice; one the session ended before the
/// other Mac took it waits and goes from the start then; one the other Mac never answered once it had all of it is
/// taken up as one the link cut, to be told where it stands. A paste isn't resumable: one landing late could overwrite
/// a newer copy on the other Mac.
enum CutRule {
  /// What to do with the transfer.
  enum Next: Equatable {
    /// It is over, so.
    case end(FileEnd)
    /// It waits for the next session: taken up, or from the start.
    case keep(resuming: Bool)
    /// It is taken up at once, on this session.
    case resumeNow
    /// It goes again from the start at once, on this session.
    case sendAgain
  }

  /// What comes next for a transfer whose stream ended.
  ///
  /// - Parameters:
  ///   - end: How the stream ended.
  ///   - resumable: Whether the transfer may be taken up: a drop, files the other Mac took to keep, or a fetch; never a
  ///     paste.
  ///   - resuming: Whether the stream took the transfer up, on this session, rather than offering it.
  ///   - sessionEnding: Whether the session is ending, as when its link dropped.
  ///   - mayHaveLanded: Whether the other Mac may have placed it already: all of it went before and no word of how it
  ///     ended came; not unless said.
  /// - Returns: What to do.
  static func next(
    after end: FileEnd,
    resumable: Bool,
    resuming: Bool,
    sessionEnding: Bool,
    mayHaveLanded: Bool = false
  ) -> Next {
    guard resumable else {
      return .end(end == .cut ? .dropped : end)
    }
    switch end == .unanswered ? .cut : end {
    case .cut where sessionEnding:
      return .keep(resuming: true)
    case .cut where resuming:
      // One that had all of it may have been placed there: it ends without word of how it went, not as one dropped.
      return .end(end == .unanswered ? .unanswered : .dropped)
    case .cut:
      return .resumeNow
    case .dropped where resuming:
      return .keep(resuming: true)
    case .refused(.gone) where resuming && mayHaveLanded:
      return .end(.unanswered)
    case .refused(.gone) where resuming:
      return sessionEnding ? .keep(resuming: false) : .sendAgain
    case .dropped where sessionEnding, .notOpened where sessionEnding:
      return .keep(resuming: resuming)
    case .notOpened where resuming && mayHaveLanded:
      return .end(.unanswered)
    case .landed, .refused, .failed, .dropped, .notOpened, .displayChanged, .unanswered, .notKept, .notControlled:
      return .end(end)
    }
  }

  /// Whether the other Mac may have placed a transfer once a stream of it ended: all of it went, the word that it was
  /// whole too or maybe, and no word of how it ended came; or it may have before, and this stream didn't show it
  /// hadn't. A resume cut short shows it hadn't: it goes on only once the other Mac answers that it holds the files
  /// unplaced, and the word that they were whole never went after.
  ///
  /// - Parameters:
  ///   - end: How the stream ended.
  ///   - resuming: Whether the stream took the transfer up.
  ///   - before: Whether it may have placed it before this stream.
  /// - Returns: Whether it may have.
  static func mayHaveLanded(after end: FileEnd, resuming: Bool, before: Bool) -> Bool {
    end == .unanswered || before && !(resuming && end == .cut)
  }
}
