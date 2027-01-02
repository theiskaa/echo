import EchoLink
import EchoWire

// The session once let in: its lanes, each a task that ends the session by throwing.
extension ViewerSession {
  /// The session once let in.
  ///
  /// - Parameters:
  ///   - link: The link.
  ///   - name: The shared Mac's name.
  ///   - standby: Dials a standby link while this one is silent; none is dialled when nil.
  /// - Throws: ``LinkError/closed`` when the link ends or is given up, ``LinkError/garbled`` when the shared Mac sends
  ///   what only a viewer may. It returns once a standby took over from a silent link, held in ``inHand``, or when
  ///   cancelled.
  func run(_ link: Link, name: String, standby: Standby? = nil) async throws(LinkError) {
    stayAwake()
    defer { letSleep() }
    // The link's sound hears from before the person can see it, so a press as soon as the picture shows is kept.
    let (sounds, line) = AsyncStream<SoundEvent>.makeStream()
    let hearing = Hearing(output: soundOutput, now: Hearing.uptime) { [clock] in try await clock.sleep(for: $0) }
    // Nothing of this link's picture shows yet, so no press is heard until it does.
    soundMayPlay.withLock { $0 = false }
    sound.withLock { $0 = (line, hearing) }
    defer {
      soundMayPlay.withLock { $0 = false }
      sound.withLock { $0 = nil }
      line.finish()
      hearing.silence()
    }
    // Silence counts from here, not from pairing, which may take the person a while.
    liveness.admitted(at: elapsed())
    watching = Watching(name: name, key: link.peer, interface: link.interface, reachedAt: link.dialledAt)
    watching?.describe(displaysBefore)
    counting.withLock { $0 = link.tally }
    publish()
    fetching = fetches?.begin()
    do {
      try await lanes(link, sounds: (sounds, line, hearing), standby: standby)
    } catch {
      endSilence(.ended)
      Log.viewing.notice("Ended: \(String(describing: error), privacy: .public)")
      throw error
    }
  }

  // Every lane of the session, until one ends it or a standby takes over, which only the standbys' task says. Each lane
  // throws only a ``LinkError``; the task group's own type can't say so.
  private func lanes(
    _ link: Link,
    sounds: (events: AsyncStream<SoundEvent>, line: AsyncStream<SoundEvent>.Continuation, hearing: Hearing),
    standby: Standby?
  ) async throws(LinkError) {
    let frames = FrameQueue<(Frame, FrameRecord)>(startsAfresh: { $0.0.flags.contains(.keyFrame) })
    let (shown, show) = AsyncStream<(FrameRecord, UInt64, UInt64)>.makeStream()
    let standbysWanted = Newest<Void>()
    measure.begin()
    stats.begin(at: now(), arrived: bytesArrived.load(ordering: .relaxed))
    // The run's last moments are logged however the lanes end.
    defer {
      if let line = measure.last(at: now()) {
        Log.picture.notice("Measured: \(line, privacy: .public)")
      }
    }
    do {
      try await withThrowingTaskGroup(of: Bool.self) { group in
        // Every task but the standby's ends the session only by throwing.
        func add(_ work: @escaping @Sendable () async throws -> Void) {
          group.addTask {
            try await work()
            return false
          }
        }
        // The shared Mac takes the session's streams before its session says anything, and ends one that came
        // before: none is opened until it has spoken.
        let spoken = Ending()
        add { try await self.control(link, spoken: spoken) }
        if let transfers {
          add {
            await spoken.wait()
            await transfers.serve(link) { self.asked.say() }
          }
        }
        if let fetches, let fetching {
          add {
            await spoken.wait()
            await fetches.serve(link, as: fetching)
          }
        }
        add { try await self.probe(link) }
        let (errands, errand) = AsyncStream<SoundErrand>.makeStream()
        add { await self.listen(link, sounds.events, telling: sounds.line, outgoing: errand, hearing: sounds.hearing) }
        add { try await self.runErrands(link, errands, hearing: sounds.hearing, telling: sounds.line) }
        add { await self.hear(link, sounds.hearing, telling: sounds.line) }
        add { await self.keepRoutes(for: link) }
        add { try await self.receive(link, into: frames) }
        add { try await self.sendInput(on: link) }
        add { try await self.decode(frames, on: link, shown: show) }
        add { await self.record(shown) }
        add { try await self.tellAsks(link) }
        add { await self.redrawWhenAsked() }
        add { await self.tick() }
        add { await self.readHealth(of: link) }
        add { try await self.watchSilence(of: link, wantStandby: standbysWanted) }
        if let standby {
          group.addTask { await self.standbys(standby, wanted: standbysWanted.values) }
        }
        add { await self.followSights() }
        defer { group.cancelAll() }
        for try await tookOver in group where tookOver {
          return
        }
      }
    } catch let error as LinkError {
      throw error
    } catch {
      throw .closed
    }
  }

  private nonisolated func keepRoutes(for link: Link) async {
    for await routes in routeLists.values {
      do throws(LinkError) {
        // Only addresses that are a tailnet device's own are kept, and names, whatever they name.
        try await store.keepRoutes(routes.list.filter(\.isTailnetDestination), for: link.peer)
      } catch {
        let reason = String(describing: error)
        Log.viewing.error("The shared Mac's routes couldn't be kept: \(reason, privacy: .public)")
      }
    }
  }

  private nonisolated func sendInput(on link: Link) async throws(LinkError) {
    defer { outbox.close() }
    while let message = await outbox.next() {
      if let sent = message.sent {
        let went = now()
        measure.inputSent(age: went > sent ? went - sent : 0)
      }
      try await link.input.send(message)
    }
  }

  // Tells the shared Mac what waits to be told, each time something is asked: the cap and whether focus is wanted
  // first, then the viewport. Each is taken just before it is sent, so a viewport given while another message was on
  // its way leaves in its place; the picture is drawn again for a new viewport without the viewport waiting for it.
  private nonisolated func tellAsks(_ link: Link) async throws(LinkError) {
    for await _ in asked.values {
      // Whether a drop's place is held is asked under the asks' lock, so a viewport given after the drop's last ask of
      // its place never leaves before its offer is answered.
      while let message = asks.withLock({ $0.next(holdingDisplay: transfers?.holdsDisplay ?? false) }) {
        if case .viewport = message {
          redraws.say()
          #if DEBUG
            measure.asked(at: now())
          #endif
        }
        try await link.control.send(message)
      }
    }
  }

  private nonisolated func redrawWhenAsked() async {
    for await _ in redraws.values {
      await playback.redraw(drawn: drawnHere)
    }
  }

  private nonisolated func tick() async {
    var ticks = 0
    while (try? await clock.sleep(for: Self.statsInterval)) != nil {
      await publishStats(closest: playback.closest)
      ticks += 1
      healthAsks.say(ticks.isMultiple(of: Self.healthEvery))
    }
  }

  // One read at a time: a report that never comes holds the connection until Network answers, so reads asked
  // meanwhile are skipped rather than piled up, the newest kept.
  private nonisolated func readHealth(of link: Link) async {
    for await logged in healthAsks.values {
      await read(await link.health(), logged: logged)
    }
  }

  private nonisolated func followSights() async {
    for await visible in sights.values {
      await pictureSeen(visible)
      // Frames go on being decoded while hidden, so the newest is here: drawing it again is enough. A session
      // whose first frames came while the window was hidden shows its picture once it is drawn.
      if visible {
        await playback.redraw(drawn: drawnHere)
      }
    }
  }

  // How the session ended, as ``SessionEnd/after(_:inFor:givenUp:standby:macEnded:)`` says: the one place the
  // standby in hand is taken over to or let go, and taken out of hand either way, so the session never keeps its
  // connection.
  func ended(_ visited: Result<Void, LinkError>) -> SessionEnd {
    let standby = inHand
    inHand = nil
    let (end, letGo) = SessionEnd.after(
      visited,
      inFor: liveness.inFor,
      givenUp: liveness.givenUp,
      standby: standby,
      macEnded: watching?.ended == true
    )
    letGo?.discard()
    return end
  }
}
