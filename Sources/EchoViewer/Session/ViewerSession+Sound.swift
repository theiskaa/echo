import EchoLink
import EchoWire

// Hearing the shared Mac: asked only when the person presses, and every link starts silent.
extension ViewerSession {
  /// Asks to hear what the shared Mac plays, or stops. Every link starts silent, and only this asks: nothing about
  /// connecting, control or the window does, and a press while no link runs is dropped. A Mac that can't send sound,
  /// or won't now, leaves the session silent and says why in ``Watching/sound``.
  ///
  /// - Parameter wanted: True to hear it, false to stop.
  public nonisolated func wantSound(_ wanted: Bool) {
    hearSound(.pressed(wanted))
  }

  nonisolated func hearSound(_ event: SoundEvent) {
    let line = soundLine.withLock { $0 }
    line?.yield(event)
  }

  /// The link's sound, for its life: the person's asks, the Mac's answers, the bounded wait for each, and the decoder
  /// and speaker made only once the Mac set sound up. Nothing runs while nothing is asked, and it all stops with the
  /// link.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - sounds: What the link's sound hears.
  ///   - hearing: What plays it.
  /// - Throws: ``LinkError`` when the link ends.
  nonisolated func listen(
    _ link: Link,
    _ sounds: AsyncStream<SoundEvent>,
    hearing: Hearing
  ) async throws(LinkError) {
    let profile = SoundRoute.profile(interface: link.interface, overTailnet: link.tally.isOverTailnet)
    let waits = Newest<UInt32>()
    async let timing: Void = Self.timeAnswers(waits.values, on: clock) { [weak self] in self?.hearSound($0) }
    var ask = SoundAsk()
    do throws(LinkError) {
      for await event in sounds {
        var steps = ask.take(event, asking: profile)
        if steps.silence {
          await hearing.stop()
        }
        if let setup = steps.prepare {
          let ready = await hearing.prepare(setup) { [weak self] in self?.wantSound(false) }
          let opened = ready ? await link.datagrams.open() : false
          if !opened {
            await hearing.stop()
          }
          steps = ask.take(.prepared(request: ask.request, epoch: opened ? setup.epoch : nil))
          if steps.silence {
            await hearing.stop()
          }
        }
        for message in steps.send {
          try await link.control.send(message)
        }
        if let request = steps.waitFor {
          waits.say(request)
        }
        await soundStood(ask.standing)
      }
    } catch {
      await hearing.stop()
      throw error
    }
    await hearing.stop()
    await timing
  }

  /// The link's one datagram reader, which starts at its first setup, so nothing is read while nothing is asked, and
  /// reads until the link ends: Network's channel ends for good once a waiting read is cancelled.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - hearing: What plays what it reads.
  nonisolated func hear(_ link: Link, _ hearing: Hearing) async {
    await hearing.waitForSetup()
    while let datagram = try? await link.datagrams.receive() {
      await hearing.take(datagram)
    }
  }

  // Each request waited on is given the time it has, then said to have had no answer, which the ask ignores once the
  // answer came.
  private nonisolated static func timeAnswers(
    _ requests: AsyncStream<UInt32>,
    on clock: any Clock<Duration>,
    telling hear: @escaping @Sendable (SoundEvent) -> Void
  ) async {
    for await request in requests {
      guard (try? await clock.sleep(for: SoundAsk.answerLimit)) != nil else {
        return
      }
      hear(.noAnswer(request))
    }
  }

  private func soundStood(_ standing: SoundStanding) {
    watching?.sound = standing
    publish()
  }
}
