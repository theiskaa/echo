import EchoLink
import EchoWire

// Hearing the shared Mac: asked only when the person presses, and every link starts silent.
extension ViewerSession {
  /// Asks to hear what the shared Mac plays, or stops. Every link starts silent, and only the person's press asks:
  /// nothing about connecting, control or the window does, and a press while no link runs is dropped. A Mac that can't
  /// send sound, or won't now, leaves the session silent and says why in ``Watching/sound``.
  ///
  /// - Parameter wanted: True to hear it, false to stop.
  public nonisolated func wantSound(_ wanted: Bool) {
    hearSound(.pressed(wanted))
  }

  /// The speaker was pressed: hears the shared Mac when nothing is asked on the running link, else stops. Unlike
  /// ``wantSound(_:)``, this goes by where the link's own ask stands, not by what the window last showed, which may
  /// still be an earlier link's.
  public nonisolated func toggleSound() {
    hearSound(.toggled)
  }

  nonisolated func hearSound(_ event: SoundEvent) {
    let line = soundLine.withLock { $0 }
    line?.yield(event)
  }

  /// The link's sound, for its life: the person's asks, the Mac's answers, the bounded wait for each, and the decoder
  /// and speaker made only once the Mac set sound up. A setup made ready is taken in behind whatever came while it was
  /// made, so a mute meanwhile is never followed by a ready. Nothing runs while nothing is asked, and it all stops with
  /// the link.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - sounds: What the link's sound hears.
  ///   - line: Where it tells itself what it learned.
  ///   - hearing: What plays it.
  /// - Throws: ``LinkError`` when the link ends.
  nonisolated func listen(
    _ link: Link,
    _ sounds: AsyncStream<SoundEvent>,
    telling line: AsyncStream<SoundEvent>.Continuation,
    hearing: Hearing
  ) async throws(LinkError) {
    let profile = SoundRoute.profile(interface: link.interface, overTailnet: link.tally.isOverTailnet)
    var ask = SoundAsk()
    var timer: Task<Void, Never>?
    defer { timer?.cancel() }
    do throws(LinkError) {
      for await event in sounds {
        let waited = ask.waitingOn
        let steps = ask.take(event, asking: profile)
        if steps.silence {
          await hearing.stop()
        }
        if let setup = steps.prepare {
          let request = ask.request
          let ready = await hearing.prepare(setup) { line.yield(.pressed(false)) }
          let opened = ready ? await link.datagrams.open() : false
          if !opened {
            await hearing.stop()
          }
          line.yield(.prepared(request: request, epoch: opened ? setup.epoch : nil))
        }
        for message in steps.send {
          try await link.control.send(message)
        }
        if ask.waitingOn != waited {
          timer?.cancel()
          timer = ask.waitingOn.map { Self.time($0, on: clock, telling: line) }
        }
        await soundStood(ask.standing)
      }
    } catch {
      await hearing.stop()
      throw error
    }
    await hearing.stop()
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
      await hearing.take(datagram)
    }
    line.yield(.unheard)
  }

  // Gives the wait with this number the time it has, then says it had no answer, which the ask ignores once the
  // answer came or another wait began. Cancelled as soon as it no longer counts.
  private nonisolated static func time(
    _ wait: UInt32,
    on clock: any Clock<Duration>,
    telling line: AsyncStream<SoundEvent>.Continuation
  ) -> Task<Void, Never> {
    // Unstructured: one wait at a time, cancelled by the link's sound as soon as the Mac's word comes, another wait
    // begins or the link ends, so nothing keeps running while sound is muted.
    Task {
      guard (try? await clock.sleep(for: SoundAsk.answerLimit)) != nil else {
        return
      }
      line.yield(.noAnswer(wait))
    }
  }

  private func soundStood(_ standing: SoundStanding) {
    watching?.sound = standing
    publish()
  }
}
