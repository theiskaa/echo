import EchoTestClock
import Testing

extension ManualClock {
  /// The waits a viewer's session keeps on its clock once the Mac let it in, for as long as its link lasts: its next
  /// probe, its next stats and its next look for silence.
  public static let sessionWaits = 3

  /// How long each of the session's waits asks to sleep: a probe every 50 ms, stats each second and a look for silence
  /// four times a second.
  public static let sessionLoops: [Duration] = [.milliseconds(50), .seconds(1), .milliseconds(250)]

  // Well short of the silence a session takes for a stall.
  private static let step = Duration.milliseconds(100)

  /// Moves the clock on by `time` a step at a time, the Mac answering after each step and the viewer reading the
  /// answer before the next: however long the time, a session hears no silence.
  ///
  /// - Parameters:
  ///   - time: How far to move the clock.
  ///   - mac: The Mac at the other end of the session.
  public func pass(_ time: Duration, answeredBy mac: AnsweringMac) async {
    var left = time
    while left > .zero {
      let step = min(left, Self.step)
      advance(by: step)
      await mac.answer()
      left -= step
    }
  }

  /// Waits until a session's waits sleep on the clock, and beside them a task for each of these lengths.
  ///
  /// - Parameters:
  ///   - others: How long each other sleeper waited for asked to sleep.
  ///   - sourceLocation: Where the test waited.
  public func untilSession(asleepBeside others: Duration..., sourceLocation: SourceLocation = #_sourceLocation) async {
    await until(asleep: Self.sessionLoops + others, sourceLocation: sourceLocation)
  }
}
