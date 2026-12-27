import EchoLink
import EchoWire

extension HeldTransfers {
  /// Takes up what is kept for a resume, for either way a transfer goes. A session handed over or ending takes nothing
  /// up: it stays kept for the next, and the stream just ends. The wait for one still under way gives way to the next
  /// opening on the line, and one still under way once the wait is over is never called gone, as it would be sent or
  /// fetched again and land twice.
  ///
  /// - Parameters:
  ///   - resume: The resume, read first on its stream.
  ///   - viewer: Its viewer.
  ///   - stream: Its stream, which is told when nothing is kept.
  ///   - line: The openings that wait behind it.
  ///   - gate: The session's gate.
  /// - Returns: What was kept, now under way again, and the ticket its end is handed over with; nil once the stream was
  ///   answered, or left with nothing said.
  nonisolated func resume<Opening>(
    _ resume: FileResume,
    of viewer: KeyHash,
    on stream: SideStream<FileMessage>,
    before line: OpeningLine<Opening>,
    gate: InputGate
  ) async -> (held: Held, ticket: Ticket)? {
    guard gate.permits(.resumes) else {
      Log.files.notice("A resume was left for the next session")
      return nil
    }
    let found = await line.untilAnother {
      await self.take(viewer, offer: resume.offer, while: { gate.permits(.resumes) })
    }
    switch found {
    case .taken(let held, let ticket):
      return (held, ticket)
    // Nothing kept: the viewer sends or fetches it afresh.
    case .gone where gate.permits(.resumes):
      Log.files.notice("A resume was refused: nothing is held")
      try? await stream.send(.refuse(.gone))
      return nil
    // Left as it is, for the viewer to come back to.
    case .gone, .left:
      Log.files.notice("A resume was left as it is: still under way, given up, or for the next session")
      return nil
    }
  }
}
