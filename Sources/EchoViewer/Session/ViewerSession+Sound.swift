import EchoLink
import EchoWire

// Hearing the shared Mac: asked only when the person presses, and every link starts silent.
extension ViewerSession {
  /// Asks to hear what the shared Mac plays, or stops. Every link starts silent, and only the person's press asks:
  /// nothing about connecting, control or the window does, and a press while no link runs is dropped. A stop silences
  /// what plays here at once, before the Mac hears of it. A Mac that can't send sound, or won't now, leaves the
  /// session silent and says why in ``Watching/sound``.
  ///
  /// - Parameter wanted: True to hear it, false to stop.
  public nonisolated func wantSound(_ wanted: Bool) {
    // A press to hear counts only beside this session's live picture, so one made over an earlier picture never
    // reaches a link that replaced it.
    guard !wanted || soundMayPlay.withLock({ $0 }) else {
      return
    }
    guard let held = sound.withLock({ $0 }) else {
      return
    }
    guard wanted else {
      held.hearing.silence()
      held.line.yield(.pressedOff)
      return
    }
    // The output is read as the person presses, not when the press is taken in, which may be after it went away.
    held.line.yield(.pressedOn(held.hearing.outputMark))
  }

  /// The device's network changed: what is asked or heard now is asked again in the profile that suits it, and every
  /// later ask on this session's links is asked in it.
  ///
  /// - Parameter network: What the device says of its network now.
  public nonisolated func soundNetwork(_ network: SoundNetwork) {
    let changed = self.network.withLock { kept in
      defer { kept = network }
      return kept != network
    }
    if changed {
      hearSound(.rerouted)
    }
  }

  /// What the sound playing now has done so far; nil while none plays.
  nonisolated var soundCounts: SoundCounts? {
    sound.withLock { $0?.hearing }?
      .counts
  }

  nonisolated func hearSound(_ event: SoundEvent) {
    let held = sound.withLock { $0 }
    held?.line.yield(event)
  }

  /// The link's sound, for its life: the person's asks, the Mac's answers, the bounded wait for each, and the decoder
  /// and speaker made only once the Mac set sound up. What it says to the Mac goes through `outgoing`, in order, so
  /// no wait on the link holds up a mute, and each wait for the Mac's word starts before what it waits on is said. A
  /// setup made ready is taken in behind whatever came while it was made, so a mute meanwhile is never followed by a
  /// ready. Nothing runs while nothing is asked, and it all stops with the link.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - sounds: What the link's sound hears.
  ///   - line: Where it tells itself what it learned.
  ///   - outgoing: Where what it has the link do goes.
  ///   - hearing: What plays it.
  nonisolated func listen(
    _ link: Link,
    _ sounds: AsyncStream<SoundEvent>,
    telling line: AsyncStream<SoundEvent>.Continuation,
    outgoing: AsyncStream<SoundErrand>.Continuation,
    hearing: Hearing
  ) async {
    let (interface, overTailnet) = (link.interface, link.tally.isOverTailnet)
    var ask = SoundAsk()
    var timer: Task<Void, Never>?
    defer { timer?.cancel() }
    for await event in sounds {
      let waited = ask.waitingOn
      let network = self.network.withLock { $0 }
      let profile = SoundRoute.profile(interface: interface, overTailnet: overTailnet, network: network)
      let steps = ask.take(event, asking: profile, lost: hearing.lost)
      if steps.silence {
        await hearing.stop()
      }
      if ask.waitingOn != waited {
        timer?.cancel()
        timer = ask.waitingOn.map { Self.time($0, lasting: ask.waitLasts, on: clock, telling: line) }
      }
      if let setup = steps.prepare {
        let request = ask.request
        let ready = await hearing.prepare(
          setup,
          on: ask.outputMark,
          moved: { line.yield(.outputMoved(epoch: setup.epoch, to: $0)) },
          ended: { line.yield(.outputEnded(epoch: setup.epoch)) }
        )
        line.yield(.prepared(request: request, epoch: setup.epoch, ready: ready))
      }
      if let errand = steps.errand {
        outgoing.yield(errand)
      }
      await soundStood(ask.standing, profile: ask.profile)
    }
    await hearing.stop()
  }

  /// Does what the link's sound has the link do, in order: opens the datagram channel, saying whether it opened, and
  /// says its messages to the Mac. A ready is said only for the setup still prepared as its turn comes, which plays
  /// from then.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - errands: What to do.
  ///   - hearing: What plays the link's sound.
  ///   - line: Where the link's sound hears whether the channel opened.
  /// - Throws: ``LinkError`` when the link ends.
  nonisolated func runErrands(
    _ link: Link,
    _ errands: AsyncStream<SoundErrand>,
    hearing: Hearing,
    telling line: AsyncStream<SoundEvent>.Continuation
  ) async throws(LinkError) {
    for await errand in errands {
      switch errand {
      case .openChannel:
        line.yield(.opened(await link.datagrams.open()))
      case .say(let message):
        try await link.control.send(message)
      case .ready(let message, let epoch):
        if hearing.play(epoch) {
          try await link.control.send(message)
        }
      }
    }
  }

  /// The link's one datagram reader, which starts at its first setup, so nothing is read while nothing is asked, and
  /// reads until the link ends: Network's channel ends for good once a waiting read is cancelled. A read that fails
  /// leaves the link's sound unavailable, as nothing more can be heard on it.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - hearing: What plays what it reads.
  ///   - line: Where the link's sound hears that reading ended.
  nonisolated func hear(_ link: Link, _ hearing: Hearing, telling line: AsyncStream<SoundEvent>.Continuation) async {
    guard await hearing.waitForSetup() else {
      return
    }
    while let datagram = try? await link.datagrams.receive() {
      hearing.take(datagram)
    }
    line.yield(.unheard)
  }

  // Gives the wait with this number the time it has, then says it had no answer, which the ask ignores once the
  // answer came or another wait began. Cancelled as soon as it no longer counts.
  private nonisolated static func time(
    _ wait: UInt32,
    lasting: Duration,
    on clock: any Clock<Duration>,
    telling line: AsyncStream<SoundEvent>.Continuation
  ) -> Task<Void, Never> {
    // Unstructured: one wait at a time, cancelled by the link's sound as soon as the Mac's word comes, another wait
    // begins or the link ends, so nothing keeps running while sound is muted.
    Task {
      guard (try? await clock.sleep(for: lasting)) != nil else {
        return
      }
      line.yield(.noAnswer(wait))
    }
  }

  private func soundStood(_ standing: SoundStanding, profile: SoundProfile?) {
    watching?.sound = standing
    watching?.soundProfile = profile
    publish()
  }
}
