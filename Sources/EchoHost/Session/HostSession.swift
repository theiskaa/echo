import EchoLink
import EchoWire

/// One viewer's session on this Mac, from the moment it is let in until it leaves: the displays, the picture for
/// what the viewer shows, its acknowledgements, its input, clock replies, this Mac's own clock probes, which time the
/// path for the picture's pacing and the side pace and rest while the viewer says its own come slower, what was copied
/// here, and files going either way.
///
/// Each lane has one reader for the session's life, and the control lane's reader never waits on the screen, so a
/// clock probe is answered the moment it arrives.
struct HostSession: Sendable {
  /// The viewer's link.
  let link: Link
  /// This Mac's screen.
  let capturing: Capturing
  /// This Mac's input.
  let posting: Posting
  /// This Mac's sound.
  let sounding: Sounding
  /// The clock's sleeps.
  let waits: Waits
  /// How the service that runs the session ends it, what it hears of it, and what it gives it of the sessions around
  /// it.
  let ties: Ties
  /// Where files the viewer drops arrive, and where files copied here are read.
  let files: Files
  /// What kind of device the viewer is: an iPhone or iPad is sent each copy here as it is made (``CopyWatch``).
  var device = ViewerKind.mac

  static let recheck = Duration.seconds(1)

  /// Serves the viewer until the link ends. Nothing is posted before the session this one replaced has let go of
  /// everything, so a key it held is never let go after this one pressed it. Whatever is still arriving is thrown away
  /// as the session ends, but for a drop cut short, which moves out to be held, and what was handed over stays kept.
  ///
  /// - Throws: ``LinkError/closed`` when the viewer leaves, ``LinkError/garbled`` when it sends what only this Mac may.
  func run() async throws(LinkError) {
    try await run(Wires(gate: startingGate()))
  }

  /// What of input goes as the session starts: control as the person here lets this viewer, which `followControlGrant`
  /// keeps, and as Accessibility says now, set once a second after by `followAccessibility`; waiting while the session
  /// replaced lets go; and the lock as posting knows it at once, so nothing is taken up across a lock the lock watch
  /// hasn't told yet.
  ///
  /// - Returns: The session's gate.
  func startingGate() -> InputGate {
    InputGate(
      posting.mayControl(),
      granted: ties.controlGrant.isAllowed,
      waiting: ties.after != nil,
      lock: posting.lockNotice()
    )
  }

  /// Serves the viewer until the link ends, as ``run()`` does, on wires a test may look at.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: As ``run()`` does.
  func run(_ wires: Wires) async throws(LinkError) {
    ties.soundGrant.tell(wires.soundGuard)
    followControlGrant(wires)
    followUnlockGrant(wires)
    let arrivals = Arrivals(
      viewer: link.peer,
      keeper: files.drops,
      landing: files.landing,
      posting: posting,
      gate: wires.gate,
      arrived: ties.arrived,
      elapsed: waits.elapsed
    )
    let offers = Offers(for: self, wires)
    // Taken before the session says anything: the viewer opens no stream until it does, and one that came before the
    // session took them would be ended at once.
    let streams = link.fileStreams()
    let why: LinkError
    do {
      try await withThrowingTaskGroup(of: Void.self) { group in
        addShowing(to: &group, wires)
        group.addTask {
          await wires.gate.given.wait()
          guard !Task.isCancelled else {
            return
          }
          try await withThrowingTaskGroup(of: Void.self) { group in
            addFocus(to: &group, wires)
            try await group.waitForAll()
          }
        }
        addInput(to: &group, wires, offers)
        addSending(to: &group, wires)
        addEnding(to: &group, wires)
        group.addTask { await sound(wires) }
        group.addTask { try await answerSound(wires) }
        group.addTask { await sendSound(wires) }
        group.addTask {
          await FileDoor.sort(
            streams,
            pause: waits.pause,
            since: { [gate = wires.gate, posting] in
              let lock = posting.lockState()
              // Not while the screen is locked, as posting or the gate knows it, nor while the viewer may not control
              // this Mac: the unlock, or control back, moves no count on.
              guard !lock.locked, !gate.isLocked, gate.may(.drops) else {
                return nil
              }
              return (gate.turns, lock.locks)
            },
            arriving: wires.arrive,
            leaving: wires.leave
          )
        }
        group.addTask { await arrivals.take(wires.arriving) }
        group.addTask { await offers.serve(wires.leaving, sent: ties.sent) }
        var failure: (any Error)?
        do {
          while try await group.next() != nil {}
        } catch {
          failure = error
        }
        // Input stops and every key held is let go of first, as nothing the group still waits for, as sound's stop,
        // may hold them back.
        stopTaking(wires)
        group.cancelAll()
        await releaseInput(wires)
        if let failure {
          throw failure
        }
      }
      why = .closed
    } catch let error as LinkError {
      why = error
    } catch {
      why = .closed
    }
    await close(wires)
    throw why
  }

  // The displays, the control lane's reader, and the picture for what the viewer shows, started again for what it
  // last showed once a picture that stopped itself may run.
  private func addShowing(to group: inout ThrowingTaskGroup<Void, any Error>, _ wires: Wires) {
    group.addTask { try await describe(wires) }
    group.addTask { try await control(wires) }
    group.addTask {
      for await _ in capturing.restarts {
        wires.showAgain()
      }
    }
    group.addTask { try await start(wires) }
  }

  // What only a viewer that may control is given, from when it first may: the pointer's shape, how a held key repeats
  // here, the focus there, and what it can open here by name.
  private func addFocus(to group: inout ThrowingTaskGroup<Void, any Error>, _ wires: Wires) {
    if let read = posting.pointerShape {
      group.addTask { try await pointer(read, wires) }
    }
    if let read = posting.keyRepeat {
      group.addTask { try await keyRepeat(read, wires) }
    }
    group.addTask { await followFocus(wires) }
    group.addTask { await lookAtFocus(wires) }
    group.addTask { try await focus(wires) }
    group.addTask { try await refusals(wires) }
    group.addTask { try await answerThings(wires) }
    group.addTask { try await answerIcons(wires) }
    // Below what the screen's picture runs at, which goes first.
    group.addTask(priority: .utility) { try await answerPictures(wires) }
    group.addTask { try await notOpened(wires) }
    group.addTask { try await windowsPlaced(wires) }
  }

  // The input lane's reader, and what input brings: a drag carried out, what was copied here, looked for as it is
  // made for an iPhone or iPad, and whether input may be posted at all.
  private func addInput(to group: inout ThrowingTaskGroup<Void, any Error>, _ wires: Wires, _ offers: Offers) {
    group.addTask { try await input(wires) }
    group.addTask { try await drags(wires, offers) }
    group.addTask { try await clipboard(wires, offers) }
    if CopyWatch.watches(device) {
      group.addTask { await watchCopies(wires) }
    }
    group.addTask { await followAccessibility(wires) }
    group.addTask { try await sayControl(wires) }
  }

  // What this Mac sends by itself: the frames, its routes once, its tailnet's Macs once to a viewer that asks, its
  // clock probes, the picture's notices and the lock.
  private func addSending(to group: inout ThrowingTaskGroup<Void, any Error>, _ wires: Wires) {
    group.addTask { try await send(wires) }
    if ties.routes != nil {
      group.addTask { try await handOver(wires) }
    }
    group.addTask { try await probe(wires) }
    group.addTask {
      for await _ in wires.healthAsks {
        await logHealth()
      }
    }
    group.addTask { try await forward(wires) }
    group.addTask { await locks(wires) }
    group.addTask { await followLid(wires) }
    group.addTask { try await sayLocks(wires) }
  }

  // The end from here, and the gate opening once the session this one replaced has let go: never for a wait cut
  // short as the session is cancelled, as the one before may still hold a key. What that session pasted here up to
  // then is taken as looked at first, so none of it goes to this viewer; a viewer back at once still gets what was
  // copied here since its last session looked.
  private func addEnding(to group: inout ThrowingTaskGroup<Void, any Error>, _ wires: Wires) {
    group.addTask { try await end(wires) }
    group.addTask {
      await ties.after?()
      guard !Task.isCancelled else {
        return
      }
      let seen = await ties.copiesSeen()
      if ties.after != nil || seen != nil {
        await posting.skipCopies(seen)
      }
      guard ties.after != nil, !Task.isCancelled else {
        return
      }
      wires.gate.open()
      changeDoor(wires) { $0.taking = true }
      wires.follow.yield(.gate)
    }
  }

  // This Mac's routes, once Tailscale answers, then its own user's other Macs once the viewer asks, as only a device
  // that can't read Tailscale itself does: once each, and nothing when Tailscale gave no answer, so what the viewer
  // kept stands, and then no ask for the Macs either. The session runs only once the viewer is let in, so nothing goes
  // before; each is read as it is sent, so a viewer stopped or forgotten meanwhile hears nothing, and nothing goes
  // once the session is ending.
  private func handOver(_ wires: Wires) async throws(LinkError) {
    guard let routes = ties.routes, wires.tailnetOpen, let heard = await routes(), wires.tailnetOpen else {
      return
    }
    try await link.control.send(.routes(Routes(firstOf: heard)))
    guard let tailnetMacs = ties.tailnetMacs else {
      return
    }
    for await _ in wires.tailnetWanted {
      guard wires.tailnetOpen, let macs = await tailnetMacs(), wires.tailnetOpen else {
        return
      }
      try await link.control.send(.tailnetMacs(TailnetMacs(firstOf: macs)))
      return
    }
  }

  /// A notice for the viewer, which the shared Mac hears too once it is sent.
  ///
  /// - Parameter notice: The notice.
  /// - Throws: ``LinkError`` when the link ends.
  func say(_ notice: Notice) async throws(LinkError) {
    try await link.control.send(.notice(notice))
    await ties.told(notice)
  }
}
