import EchoLink
import EchoWire
import Foundation

extension HostService {
  // A Mac let in, before its session.
  private struct Guest {
    let number: Int
    let link: Link
    // Its name and kind of device, as it said them.
    let viewer: Hello
    // Its row among the paired Macs, when it was let in without asking.
    let known: PairedMac?
    // What the person here chose as they let it in, when they were asked, and whether it was saved as they asked.
    let choice: Choice?
    let saved: Bool
    // How many times its key had been taken back here as it said hello.
    let revocations: Int

    // Whether it was let in as a paired Mac, rather than once: Forget then turns it away.
    var paired: Bool { known != nil || choice?.remember == true }
  }

  // A session registered as the one running, before it starts.
  private struct Seat {
    let number: Int
    let link: Link
    let showingPointer: Bool
    // What kind of device the viewer said it is.
    let device: ViewerKind
    // Whether the viewer was let in as a paired Mac, and how many asks of Tailscale had started as it was seated.
    let paired: Bool
    let asksBefore: Int
    // How many times its key had been taken back here as it said hello: a Forget begun since keeps its picture from
    // being kept as it ends.
    let revocations: Int
    // This Mac's input, which says it has let go of everything as it finishes.
    let posting: Posting
    // How this Mac's screen stands from the moment it was seated.
    let locks: AsyncStream<ScreenLock>
    let ended: AsyncStream<Closing>
    // Whether it may hear this Mac.
    let soundGrant: SoundGrant
    // Whether it may control this Mac.
    let controlGrant: Grant
    // Whether it may unlock this Mac from its lock screen.
    let unlockGrant: Grant
    // The session this one took the place of.
    let previous: Current?
    let lettingGo: LettingGo
    let finished: AsyncStream<Void>.Continuation
  }

  /// Lets one connected Mac in, then runs its session until it ends.
  ///
  /// - Parameter link: The new link.
  func serve(_ link: Link) async {
    connections += 1
    let number = connections
    guard let guest = await admit(link, number) else {
      return
    }
    letIn += 1
    defer {
      letIn -= 1
      settle()
    }
    let (control, posting) = await prepare(for: guest)
    guard let seat = await seat(guest, control: control, posting: posting) else {
      await posting.close()
      await turnAway(link)
      return
    }
    defer {
      seat.lettingGo.done()
      seat.finished.finish()
    }
    if let previous = seat.previous {
      await within(Self.keptWait, pause: pause) {
        for await _ in previous.done {}
      }
    }
    guard await !endedBeforeStart(seat) else {
      return
    }
    // A picture kept that doesn't fit this session stops before it starts: one ended from here meanwhile never starts
    // either. One that fits is taken only after that last wait, so nothing waits between it and the start.
    let (taken, unfit) = warm.take(for: link.peer, showingPointer: seat.showingPointer)
    if let unfit {
      await unfit.finish()
      guard await !endedBeforeStart(seat) else {
        return
      }
    }
    await run(seat, kept: taken)
    over(number)
  }

  // Whether the session was ended from here, or sharing turned off, while it waited to start: then it never starts,
  // and ends as a session that ran does, so Stop and updates go on.
  private func endedBeforeStart(_ seat: Seat) async -> Bool {
    guard ending[seat.number] != nil || sharingStops else {
      return false
    }
    await seat.posting.close()
    await HostSession.sayGoodbye(farewell, on: seat.link, pause: pause)
    over(seat.number)
    return true
  }

  // Lets the Mac in, by its place among the paired Macs or by the person's answer; nil when it wasn't, once it was
  // given a moment to read why.
  // A Mac the list in memory doesn't allow is asked about without a read of the saved list here, so a crowd of them
  // never queues one that is allowed behind their reads; one it allows is read again whole first, as another copy of
  // Echo may have taken its leave back.
  private func admit(_ link: Link, _ number: Int) async -> Guest? {
    let revocations = revocations.count(of: link.peer)
    var known: PairedMac?
    if store.allowedHere.contains(link.peer) {
      known = await store.confirmed(link.peer)
        .flatMap { $0.mayConnectHere ? $0 : nil }
    }
    let viewer: Hello
    do {
      viewer = try await Admission.admit(
        link,
        as: name,
        paired: known != nil,
        approval: approval(for: link, number),
        pause: pause
      )
    } catch {
      pending[number] = nil
      Log.sharing.notice("\(Self.notLetIn(error, overTailnet: link.tally.isOverTailnet), privacy: .public)")
      // An exchange that began stays this Mac's until its answer is read, so an update doesn't cut the reading short.
      await sendAway(link)
      endExchange(number)
      return nil
    }
    endExchange(number)
    let answered = pending.removeValue(forKey: number)
    return Guest(
      number: number,
      link: link,
      viewer: viewer,
      known: known,
      choice: answered?.choice,
      saved: answered?.saved ?? false,
      revocations: revocations
    )
  }

  /// The log's line for a device that wasn't let in: one that left first, as a look by an Echo up to 0.3.0 does, told
  /// apart from one turned away, and either by the way it came, judged from its address's range, never the address.
  ///
  /// - Parameters:
  ///   - error: Why it wasn't let in.
  ///   - overTailnet: Whether it came over Tailscale; nil when its way couldn't be read.
  /// - Returns: The line.
  static func notLetIn(_ error: LinkError, overTailnet: Bool?) -> String {
    let way = overTailnet.map { $0 ? "over Tailscale" : "on this network" } ?? "a way it can't tell"
    guard error != .closed else {
      return "A device left before it was let in, \(way)"
    }
    return "A device wasn't let in, \(way): \(error)"
  }

  // What the Mac let in may do, and this Mac's input for its session, made before the session is registered so
  // nothing waits between the last checks and that.
  private func prepare(for guest: Guest) async -> (control: Bool, posting: Posting) {
    // Allowed at the prompt just now: the person here chose to let it in, whatever Stop said before.
    if guest.choice != nil {
      stopped[guest.link.peer] = nil
    }
    let control = guest.known?.mayControl ?? guest.choice?.control ?? false
    // A Mac renamed in Echo there is listed here by its new name, so a message there that sends the person to its row
    // here names it as the row does, unless another name was chosen for it here; and drawn as the device it said it
    // is. One that can't be saved leaves the old; the Mac still gets in.
    if let known = guest.known, known.name != guest.viewer.name || known.device != guest.viewer.device {
      try? await store.heard(known.key, guest.viewer)
    }
    return (control, await machine.posting())
  }

  // Registers the Mac's session as the one running, the session before giving way; nil when sharing was turned off,
  // or the Mac forgotten or stopped, while it was being let in, also one paired just now and forgotten before this,
  // or when it left meanwhile, so a Mac gone never ends the session running.
  // Nothing waits between those checks and the session being registered, so Stop, Forget, sharing off or a newer
  // session reach it from then on.
  private func seat(_ guest: Guest, control chosen: Bool, posting: Posting) async -> Seat? {
    let link = guest.link
    let locks = machine.locks()
    let lock = await locks.first { _ in true }
    // Allowed by the list, or remembered as the person here allowed it just now: either must still be allowed, and
    // may control as the list says now, as Forget or a change may have come since. A Forget here since it said hello
    // turns it away, whatever the list says by now.
    let listed = guest.saved || guest.known != nil
    let still = listed ? await store.confirmed(link.peer) : nil
    let forgotten =
      (listed && still?.mayConnectHere != true) || !revocations.stands(link.peer, since: guest.revocations)
    let control = listed ? mayControl(link.peer, saved: still) : chosen
    let now = elapsed()
    stopped = stopped.filter { now - $0.value < Self.stopHolds }
    let isStopped = stopped[link.peer] != nil
    guard !sharingStops, !full.hasEnded, !forgotten, !isStopped, !Task.isCancelled, !link.hasEnded else {
      return nil
    }
    // A viewer that can only watch, by its leave or because this Mac can't post without Accessibility, sees this Mac's
    // pointer; one that can control draws its own. A viewer that may control but chooses Watch sees none. The picture
    // starts so, and the session changes it as either does.
    let posts = posting.mayControl()
    let showingPointer = !(control && posts)
    // The session running gives way, its picture kept for this one when it is the same viewer's with the same pointer.
    let previous = current
    let closing = previous.map {
      HandoverRule.closing(
        ($0.key, !($0.controlGrant.isAllowed && posts)),
        for: link.peer,
        showingPointer: showingPointer
      )
    }
    end(closing ?? .goodbye)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    let lettingGo = LettingGo(after: lastLettingGo)
    lastLettingGo = lettingGo
    let (done, finished) = AsyncStream<Void>.makeStream()
    // A paired viewer may hear the Mac as the person here answered for it, and they are asked once it asks if they
    // haven't; one let in once never may.
    let number = guest.number
    let soundGrant = SoundGrant(
      leave: hearNoes.holds(link.peer) ? false : still?.mayHear,
      paired: guest.paired,
      ask: { [weak self] asks in await self?.askToHear(asks, number) },
      hearing: { [weak self] on in await self?.hears(on, number) }
    )
    let controlGrant = Grant(control, mayBeGiven: guest.paired)
    // Only a paired viewer that may control this Mac may unlock it, as the person here allowed, while no off is saving.
    let unlocks = guest.paired && control && mayUnlock(link.peer, saved: still)
    let unlockGrant = Grant(unlocks, mayBeGiven: guest.paired)
    var posting = posting
    let (releasing, copiesSeen, key) = (posting.release, posting.copiesSeen, link.peer)
    posting.release = { [weak self] in
      await releasing()
      // Before the next session may start, which asks for it.
      await self?.endCopies(number, for: key, through: await copiesSeen())
      lettingGo.done()
    }
    current = Current(
      number: guest.number,
      key: link.peer,
      end: end,
      soundGrant: soundGrant,
      controlGrant: controlGrant,
      unlockGrant: unlockGrant,
      done: done
    )
    // Said at once, so no one hears of the viewer before what it may do, or before whether anyone here can see it.
    var seated = state
    seated.viewer = guest.viewer.name
    seated.viewerDevice = guest.viewer.device
    seated.viewerKey = link.peer
    seated.viewerMayControl = control
    seated.askingToHear = nil
    seated.viewerHears = false
    seated.lock = lock ?? .unlocked
    state = seated
    return Seat(
      number: guest.number,
      link: link,
      showingPointer: showingPointer,
      device: guest.viewer.device,
      paired: guest.paired,
      asksBefore: tailnetAsks,
      revocations: guest.revocations,
      posting: posting,
      locks: locks,
      ended: ended,
      soundGrant: soundGrant,
      controlGrant: controlGrant,
      unlockGrant: unlockGrant,
      previous: previous,
      lettingGo: lettingGo,
      finished: finished
    )
  }

  // Runs the session on the picture kept for it, or a new one, until it ends. Stop, Forget, a newer session or sharing
  // turned off ends it from here, through `ended`: the session stops posting and showing at once and tells the
  // viewer, so it ends the visit rather than connecting again.
  private func run(_ seat: Seat, kept taken: Kept?) async {
    let kept = taken?.handOver()
    let capturing = kept ?? machine.capturing(seat.showingPointer)
    Log.sharing.notice("A session started\(kept == nil ? "" : ", its picture kept running", privacy: .public)")
    // While a Mac watches, this one stays awake with its display on, or the picture would stop as it idled.
    let awake = ProcessInfo.processInfo.beginActivity(
      options: [.idleSystemSleepDisabled, .idleDisplaySleepDisabled],
      reason: "Another device is watching this Mac"
    )
    defer { ProcessInfo.processInfo.endActivity(awake) }
    var session = HostSession(
      link: seat.link,
      capturing: capturing,
      posting: seat.posting,
      sounding: machine.sounding,
      waits: HostSession.Waits(pause: pause, pace: pause, quiet: pause, elapsed: elapsed, drag: pause),
      ties: ties(of: seat),
      files: HostSession.Files(landing: machine.landing(), drops: drops, fetches: fetches, source: .disk)
    )
    session.device = seat.device
    async let _: Void = follow(seat.locks, seat.number)
    do throws(LinkError) {
      try await session.run()
    } catch {
      Log.sharing.notice("A session ended: \(String(describing: error), privacy: .public)")
    }
  }

  // What ties the session to this service: its end from here, what it reports, and its picture kept as it ends.
  private func ties(of seat: Seat) -> HostSession.Ties {
    let (number, key) = (seat.number, seat.link.peer)
    let (paired, asksBefore, revocations) = (seat.paired, seat.asksBefore, seat.revocations)
    return HostSession.Ties(
      ended: seat.ended,
      after: seat.lettingGo.before.map { before in { @Sendable in await before.wait() } },
      copiesSeen: { [weak self] in await self?.beginCopies(number, for: key) },
      retire: { [weak self] capturing in
        guard let self else {
          await capturing.finish()
          return
        }
        await self.keep(capturing, for: key, since: revocations)
      },
      told: { [weak self] notice in await self?.noted(notice, number) },
      arrived: { [weak self] name, count in await self?.transferred(name, count, .arrived, number) },
      sent: { [weak self] name, count in await self?.transferred(name, count, .sent, number) },
      routes: tailnet == nil
        ? nil
        : { @Sendable [weak self] in
          await self?.tailnetRoutes(for: number, key: key, paired: paired, asksBefore: asksBefore)
        },
      tailnetMacs: tailnet == nil
        ? nil
        : { @Sendable [weak self] in await self?.tailnetMacs(for: number, key: key, paired: paired) },
      controlGrant: seat.controlGrant,
      soundGrant: seat.soundGrant,
      unlockGrant: seat.unlockGrant
    )
  }
}
