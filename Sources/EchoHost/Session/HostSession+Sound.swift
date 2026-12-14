import EchoLink
import EchoWire

extension HostSession {
  // The setup the viewer hears, or waits to: its request and epoch, its capture, and its line to the sender.
  private struct Served {
    let request: UInt32
    let epoch: UInt32
    let profile: SoundProfile
    let listening: Listening
    let line: SoundLine
    var started = false
    // Checks the lease while sound goes; nil before.
    var lease: Task<Void, Never>?
  }

  // What the sound owner keeps between wakes.
  private struct Owned {
    var served: Served?
    // The newest ask taken up.
    var taken: UInt32 = 0
    // The ask waiting for the person here to answer whether the viewer may hear this Mac.
    var asking: UInt32?
    var epoch: UInt32 = 0
  }

  /// Owns the Mac's sound for the session's life. On each news of ``SoundGuard`` it acts on the newest of what stands:
  /// a setup no longer admitted stops first, then an ask waiting for the person here is answered once they did, then
  /// the newest ask not yet taken up is answered, then a ready that names the setup waiting starts its capture.
  /// Nothing is made or captured until a viewer that may hear it asks, nothing runs while it doesn't, and everything
  /// stops as the session ends, however it ends. Answers go out through ``answerSound(_:)``, so a slow send never
  /// holds a stop up.
  ///
  /// - Parameter wires: What the session's tasks share.
  func sound(_ wires: Wires) async {
    var owned = Owned()
    for await _ in wires.soundGuard.wakes {
      guard await settle(&owned, wires) else {
        break
      }
    }
    await stop(&owned.served, wires)
    wires.soundAnswers.finish()
  }

  // Acts on the news until nothing more is owed: false once the session is ending.
  private func settle(_ owned: inout Owned, _ wires: Wires) async -> Bool {
    while true {
      let news = wires.soundGuard.news
      guard !news.ended else {
        return false
      }
      if let served = owned.served, !news.admits(served.request) || news.failed?.epoch == served.epoch {
        await stop(&owned.served, wires)
        // A newer ask replaced it, and is answered itself; otherwise the viewer hears why it stopped.
        if news.wanted?.request == served.request {
          let failed = news.failed.flatMap { $0.epoch == served.epoch ? $0.answer : nil }
          answer(served.request, failed ?? .stopped, wires)
        }
        continue
      }
      if let asking = owned.asking, news.wanted?.request != asking || news.leave != nil || !news.stands(asking) {
        owned.asking = nil
        if news.leave == nil {
          await ties.soundGrant.askedNoMore()
        }
        // Answered yes by the person here, it goes on; no, it is denied; ended meanwhile, as by a lock, it stops;
        // replaced, the newer ask is answered itself.
        if let wanted = news.wanted, wanted.request == asking {
          if news.stands(asking) {
            await consider(wanted, news, &owned, wires)
          } else {
            abandon(asking, as: news.leave == false ? .denied : .stopped, wires)
          }
        }
        continue
      }
      if let wanted = news.wanted, wanted.request > owned.taken {
        guard wanted.profile == nil || news.locked != nil else {
          // The ask waits for the lock to be read.
          return true
        }
        owned.taken = wanted.request
        await consider(wanted, news, &owned, wires)
        continue
      }
      if let served = owned.served, !served.started, let ready = news.ready, ready.request == served.request,
        ready.epoch == served.epoch
      {
        await begin(&owned, wires)
        continue
      }
      return true
    }
  }

  // Answers an ask: sets up the encoder and says configured when the gate opens and the link carries datagrams, has
  // the person here asked when they haven't answered yet, or says why not. The channel is opened only for an ask that
  // may be heard.
  private func consider(_ wanted: SoundWanted, _ news: SoundGuard.News, _ owned: inout Owned, _ wires: Wires) async {
    let verdict = SoundGate.verdict(
      asked: wanted.profile,
      // A screen that can't be read counts as locked.
      locked: news.locked.map { $0 || !sounding.unlockedHere() },
      leave: news.withdrawn ? false : news.leave
    )
    let profile: SoundProfile
    switch verdict {
    case .wait:
      return
    case .ask:
      owned.asking = wanted.request
      answer(wanted.request, .asking, wires)
      return await ties.soundGrant.askPerson()
    case .off:
      return answer(wanted.request, .off, wires)
    case .denied:
      return answer(wanted.request, .denied, wires)
    case .listen(let listened):
      profile = listened
    }
    let carries = await link.datagrams.open()
    // Anything may have come while the channel opened: an ask no longer admitted is answered only if it is still
    // the newest.
    guard wires.soundGuard.news.admits(wanted.request) else {
      return abandon(wanted.request, as: .denied, wires)
    }
    guard carries else {
      return answer(wanted.request, .unavailable, wires)
    }
    owned.epoch = owned.epoch == .max ? 1 : owned.epoch + 1
    let epoch = owned.epoch
    let line = SoundLine(epoch: epoch) { batch in
      if case .dropped(let pushedOut) = wires.sendSound.yield(batch) {
        pushedOut.tally.replaced(pushedOut.datagrams.count)
      }
    }
    guard
      let listening = sounding.prepare(
        profile,
        { line.carry($0) },
        { wires.soundGuard.fail(epoch, .stopped) }
      ),
      let setup = SoundSetup(epoch: epoch, profile: profile, cookie: listening.cookie)
    else {
      return answer(wanted.request, .unavailable, wires)
    }
    owned.served = Served(
      request: wanted.request,
      epoch: epoch,
      profile: profile,
      listening: listening,
      line: line
    )
    answer(wanted.request, .configured(setup), wires)
  }

  // Starts the capture of the setup waiting, its ready in, its lease running from now. The screen is read again before
  // it starts and before its line opens; the capture itself checks once more that the ask stands before it starts,
  // and anything that ended the ask meanwhile stops it before a packet goes.
  private func begin(_ owned: inout Owned, _ wires: Wires) async {
    guard var served = owned.served else {
      return
    }
    served.started = true
    wires.soundGuard.leaseStarts()
    served.lease = lease(served.request, tally: served.line.tally, wires)
    owned.served = served
    let (request, soundGuard) = (served.request, wires.soundGuard)
    let stands: @Sendable () -> Bool = { soundGuard.news.admits(request) }
    guard sounding.unlockedHere(), await started(served.listening, while: stands) else {
      await stop(&owned.served, wires)
      // A capture that couldn't start leaves the Mac without sound; one held back by a lock or a newer ask stopped.
      guard stands(), sounding.unlockedHere() else {
        return abandon(served.request, as: .stopped, wires)
      }
      return answer(served.request, .unavailable, wires)
    }
    guard sounding.unlockedHere(), wires.soundGuard.open(served.line, for: served.request) else {
      await stop(&owned.served, wires)
      return abandon(served.request, as: .stopped, wires)
    }
    Log.sound.notice("Sound started: profile \(served.profile.rawValue, privacy: .public)")
    answer(served.request, .listening, wires)
    await ties.soundGrant.heard(true)
  }

  // A capture's start, waited for at most ``SoundLimits/startLasts``: one that answers later is stopped on its own.
  private func started(_ listening: Listening, while stands: @escaping @Sendable () -> Bool) async -> Bool {
    let stopLate: @Sendable (Bool) -> Void = { late in
      if late {
        // Unstructured: a start given up on that ran after all is stopped, and nothing waits on it.
        Task { await listening.stop() }
      }
    }
    let started = try? await withDeadline(
      SoundLimits.startLasts,
      failure: LinkError.notOpened,
      cancelled: .closed,
      pause: waits.pause,
      lost: stopLate
    ) { () async throws(LinkError) -> Bool in
      await listening.start(stands)
    }
    return started ?? false
  }

  // Checks, from an ask's ready while its sound starts and goes, that the viewer is still heard and this Mac's screen
  // still reads as unlocked with this account in front: a mute that can't reach this Mac, a sleep or a switch of
  // users no notice told of ends the ask. It ends only its own ask, never a newer one. Every few checks it logs what
  // went so far, so a run that never stops cleanly still leaves its numbers.
  private func lease(_ request: UInt32, tally: SoundTally, _ wires: Wires) -> Task<Void, Never> {
    let (pause, sounding) = (waits.pause, sounding)
    // Unstructured: runs only while sound starts and goes, cancelled as it stops.
    return Task {
      var checks = 0
      while (try? await pause(SoundLimits.leaseCheck)) != nil {
        checks += 1
        if checks.isMultiple(of: SoundLimits.checksPerLog) {
          Log.sound.notice("Sound going: \(tally.logLine, privacy: .public)")
        }
        let unlocked = sounding.unlockedHere()
        if wires.soundGuard.lapse(request, after: SoundLimits.leaseChecks, unlocked: unlocked) {
          return
        }
      }
    }
  }

  // Stops what is served, its line first, so nothing more is sent, then its capture, waited for at most
  // ``SoundLimits/stopLasts`` even as the session ends.
  private func stop(_ served: inout Served?, _ wires: Wires) async {
    guard let current = served else {
      return
    }
    served = nil
    current.lease?.cancel()
    wires.soundGuard.close()
    current.line.close()
    let pause = waits.pause
    // Unstructured: a stop isn't cut short by the session's end, as a capture left running would go on recording.
    await Task {
      _ = try? await withDeadline(SoundLimits.stopLasts, failure: LinkError.notOpened, cancelled: .closed, pause: pause)
      {
        () async throws(LinkError) in
        await current.listening.stop()
      }
    }
    .value
    Log.sound.notice("Sound stopped: \(current.line.tally.logLine, privacy: .public)")
    if current.started {
      await ties.soundGrant.heard(false)
    }
  }

  // An ask that was ended while it was taken up, by a lock, the person here or the lease: the viewer is told `answer`
  // if it is still the newest; a newer ask is answered itself.
  private func abandon(_ request: UInt32, as answer: SoundAnswer, _ wires: Wires) {
    let news = wires.soundGuard.news
    if news.wanted?.request == request, !news.ended {
      self.answer(request, answer, wires)
    }
  }

  private func answer(_ request: UInt32, _ answer: SoundAnswer, _ wires: Wires) {
    if let state = SoundState(request: request, answer: answer) {
      wires.soundAnswers.yield(state)
    }
  }

  /// Sends the sound owner's answers, in order, so the owner never waits on the control lane.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func answerSound(_ wires: Wires) async throws(LinkError) {
    // An answer that sets up or starts sound for an ask that ended while it waited is never said.
    for await state in wires.soundAnswered where wires.soundGuard.answers(state) {
      try await link.control.send(.sound(state))
    }
  }

  /// Sends the sound the owner's lines hand on, batch by batch, the newest few waiting while one goes, and each
  /// datagram only if its setup still sends at the moment it is handed over. A datagram that fails is dropped, never
  /// the session; a run of them ends the ask as unavailable.
  ///
  /// - Parameter wires: What the session's tasks share.
  func sendSound(_ wires: Wires) async {
    // Failures in a row of the setup failing now: each setup counts its own.
    var failures = (epoch: UInt32(0), count: 0)
    let lockState = posting.lockState
    for await batch in wires.soundOut {
      if batch.epoch != failures.epoch {
        failures = (batch.epoch, 0)
      }
      for datagram in batch.datagrams {
        // The poster hears of a lock the moment macOS posts it, before the session's reader of it does.
        let permitted: @Sendable () -> Bool = { wires.soundGuard.sends(batch.epoch) && !lockState().locked }
        do {
          if try await link.datagrams.send(datagram, if: permitted) {
            batch.tally.sent(datagram.count)
            failures.count = 0
          } else {
            batch.tally.withheld()
          }
        } catch {
          guard permitted() else {
            batch.tally.withheld()
            continue
          }
          batch.tally.failed()
          failures.count += 1
          if failures.count == SoundLimits.failuresInARow {
            Log.sound.error("Sound stopped: the connection took none of the last \(failures.count) packets")
            wires.soundGuard.fail(batch.epoch, .unavailable)
          }
        }
      }
    }
  }
}
