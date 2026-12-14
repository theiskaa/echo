import EchoLink
import EchoWire

// Hearing the shared Mac: asked only when the person presses, and every session starts silent.
extension ViewerSession {
  /// Asks to hear what the shared Mac plays, or stops. The session starts silent, and only this asks: nothing about
  /// connecting, control or the window does. A Mac that can't send sound, or won't now, leaves the session silent and
  /// says why in ``Watching/sound``.
  ///
  /// - Parameter wanted: True to hear it, false to stop.
  public nonisolated func wantSound(_ wanted: Bool) {
    hearSound.yield(.pressed(wanted))
  }

  /// The session's sound, for its life: the person's asks, the Mac's answers, and the bounded wait for each answer.
  /// Nothing runs while nothing is asked.
  ///
  /// - Parameter link: The session's link.
  /// - Throws: ``LinkError`` when the link ends.
  nonisolated func listen(_ link: Link) async throws(LinkError) {
    let profile = SoundRoute.profile(interface: link.interface, overTailnet: link.tally.isOverTailnet)
    let waits = Newest<UInt32>()
    async let timing: Void = Self.timeAnswers(waits.values, on: clock, telling: hearSound)
    var ask = SoundAsk()
    for await event in sounds {
      var steps = ask.take(event, asking: profile)
      if steps.prepare != nil {
        steps = ask.take(.prepared(request: ask.request, epoch: nil))
      }
      for message in steps.send {
        try await link.control.send(message)
      }
      if let request = steps.waitFor {
        waits.say(request)
      }
      await soundStood(ask.standing)
    }
    await timing
  }

  // Each request waited on is given the time it has, then said to have had no answer, which the ask ignores once the
  // answer came.
  private nonisolated static func timeAnswers(
    _ requests: AsyncStream<UInt32>,
    on clock: any Clock<Duration>,
    telling hear: AsyncStream<SoundEvent>.Continuation
  ) async {
    for await request in requests {
      guard (try? await clock.sleep(for: SoundAsk.answerLimit)) != nil else {
        return
      }
      hear.yield(.noAnswer(request))
    }
  }

  private func soundStood(_ standing: SoundStanding) {
    watching?.sound = standing
    publish()
  }
}
