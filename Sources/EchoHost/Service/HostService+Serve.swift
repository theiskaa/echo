import EchoLink
import EchoWire
import Foundation

extension HostService {
  // A Mac let in, before its session.
  private struct Guest {
    let number: Int
    let link: Link
    // Its name, as it said it.
    let viewer: String
    // Its row among the paired Macs, when it was let in without asking.
    let known: PairedMac?
    // Whether the person here chose to remember it as it was let in.
    let remembered: Bool
    // How many times its key had been taken back here as it said hello.
    let revocations: Int

    // Whether it was let in as a paired Mac, rather than once: Forget then turns it away.
    var paired: Bool { known != nil || remembered }
  }

  // A session registered as the one running, before it starts.
  private struct Seat {
    let number: Int
    let link: Link
    let control: Bool
    let showingPointer: Bool
    // Whether the viewer was let in as a paired Mac, and how many asks of Tailscale had started as it was seated.
    let paired: Bool
    let asksBefore: Int
    // This Mac's input, which says it has let go of everything as it finishes.
    let posting: Posting
    let ended: AsyncStream<Closing>
    // Whether it may hear this Mac.
    let soundGrant: SoundGrant
    // The session this one took the place of.
    let previous: Current?
    let lettingGo: AsyncStream<Void>.Continuation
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
      choices[number] = nil
      await posting.finish()
      await HostSession.sayGoodbye(on: link, pause: pause)
      return
    }
    defer {
      seat.lettingGo.finish()
      seat.finished.finish()
    }
    if let previous = seat.previous {
      await HostSession.within(Self.keptWait, pause: pause) {
        for await _ in previous.done {}
      }
    }
    // Ended from here while it waited: it never starts, and ends as a session that ran does, so Stop and updates go on.
    guard ending[number] == nil else {
      await seat.posting.finish()
      await HostSession.sayGoodbye(on: link, pause: pause)
      over(number)
      return
    }
    await run(seat)
    over(number)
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
    let viewer: String
    do {
      viewer = try await Admission.admit(
        link,
        as: name,
        paired: known != nil,
        approval: approval(for: link, number),
        pause: pause
      )
    } catch {
      endExchange(number)
      choices[number] = nil
      remembered.remove(number)
      Log.sharing.notice("\(Self.notLetIn(error, overTailnet: link.tally.isOverTailnet), privacy: .public)")
      // The refusal was the last thing sent: the viewer is given a moment to read it before the link goes.
      await HostSession.awaitClose(of: link, within: HostSession.goodbye, pause: pause)
      return nil
    }
    endExchange(number)
    let remembered = choices[number]?.remember ?? false
    return Guest(
      number: number,
      link: link,
      viewer: viewer,
      known: known,
      remembered: remembered,
      revocations: revocations
    )
  }

  /// The log's line for a device that wasn't let in: one that left first, as a look's probe does, told apart from one
  /// turned away, and either by the way it came, judged from its address's range, never the address.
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
    if choices[guest.number] != nil {
      stopped[guest.link.peer] = nil
    }
    let control = guest.known?.mayControl ?? choices.removeValue(forKey: guest.number)?.control ?? false
    // A Mac renamed in Echo there is listed here by its new name, so what names it here, as "on …, forget …" there,
    // finds its row. A name that can't be saved leaves the old one listed; the Mac still gets in.
    if let known = guest.known, known.name != guest.viewer {
      try? await store.rename(known.key, to: guest.viewer)
    }
    return (control, await machine.posting())
  }

  // Registers the Mac's session as the one running, the session before giving way; nil when sharing was turned off,
  // or the Mac forgotten or stopped, while it was being let in, also one paired just now and forgotten before this.
  // Nothing waits between those checks and the session being registered, so Stop, Forget, sharing off or a newer
  // session reach it from then on.
  private func seat(_ guest: Guest, control chosen: Bool, posting: Posting) async -> Seat? {
    let link = guest.link
    // Allowed by the list, or remembered as the person here allowed it just now: either must still be allowed, and
    // may control only if the list still says so, as Forget or a change may have come since. A Forget here since it
    // said hello turns it away, whatever the list says by now.
    let listed = remembered.remove(guest.number) != nil || guest.known != nil
    let still = listed ? await store.confirmed(link.peer) : nil
    let forgotten =
      (listed && still?.mayConnectHere != true) || !revocations.stands(link.peer, since: guest.revocations)
    let control = chosen && (!listed || still?.mayControl == true)
    let now = elapsed()
    stopped = stopped.filter { now - $0.value < Self.stopHolds }
    let isStopped = stopped[link.peer] != nil
    guard !sharingStops, !full.hasEnded, !forgotten, !isStopped else {
      return nil
    }
    // A viewer that can only watch, by its leave or because this Mac can't post without Accessibility, sees this Mac's
    // pointer; one that can control draws its own. A viewer that may control but chooses Watch sees none: the
    // pointer is set as the stream starts, for the session.
    let showingPointer = !(control && posting.mayControl())
    // The session running gives way, its picture kept for this one when it is the same viewer's with the same pointer.
    let previous = current
    let closing = previous.map {
      HandoverRule.closing(($0.key, $0.showingPointer), for: link.peer, showingPointer: showingPointer)
    }
    end(closing ?? .goodbye)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    let (letGo, lettingGo) = AsyncStream<Void>.makeStream()
    let (done, finished) = AsyncStream<Void>.makeStream()
    // A paired viewer may hear the Mac as the person here answered for it, and they are asked once it asks if they
    // haven't; one let in once never may.
    let number = guest.number
    let soundGrant = SoundGrant(
      leave: (still ?? guest.known)?.mayHear,
      paired: guest.paired,
      ask: { [weak self] asks in await self?.askToHear(asks, number) },
      hearing: { [weak self] on in await self?.hears(on, number) }
    )
    var posting = posting
    let finishing = posting.finish
    posting.finish = {
      await finishing()
      lettingGo.finish()
    }
    current = Current(
      number: guest.number,
      key: link.peer,
      showingPointer: showingPointer,
      end: end,
      soundGrant: soundGrant,
      letGo: letGo,
      done: done
    )
    // Said at once, so no one hears of the viewer before what it may do.
    var seated = state
    seated.viewer = guest.viewer
    seated.viewerKey = link.peer
    seated.viewerMayControl = control
    seated.askingToHear = nil
    seated.viewerHears = false
    state = seated
    return Seat(
      number: guest.number,
      link: link,
      control: control,
      showingPointer: showingPointer,
      paired: guest.paired,
      asksBefore: tailnetAsks,
      posting: posting,
      ended: ended,
      soundGrant: soundGrant,
      previous: previous,
      lettingGo: lettingGo,
      finished: finished
    )
  }

  // Runs the session on the picture kept for it, or a new one, until it ends. Stop, Forget, a newer session or sharing
  // turned off ends it from here, through `ended`: the session stops posting and showing at once and tells the
  // viewer, so it ends the visit rather than connecting again.
  private func run(_ seat: Seat) async {
    let (taken, unfit) = warm.take(for: seat.link.peer, showingPointer: seat.showingPointer)
    await unfit?.finish()
    let kept = taken?.handOver()
    let capturing = kept ?? machine.capturing(seat.showingPointer)
    Log.sharing.notice("A session started\(kept == nil ? "" : ", its picture kept running", privacy: .public)")
    // While a Mac watches, this one stays awake with its display on, or the picture would stop as it idled.
    let awake = ProcessInfo.processInfo.beginActivity(
      options: [.idleSystemSleepDisabled, .idleDisplaySleepDisabled],
      reason: "Another Mac is watching this one"
    )
    defer { ProcessInfo.processInfo.endActivity(awake) }
    let session = HostSession(
      link: seat.link,
      capturing: capturing,
      posting: seat.posting,
      sounding: machine.sounding,
      mayControl: seat.control,
      waits: HostSession.Waits(pause: pause, pace: pause, quiet: pause, elapsed: elapsed, drag: pause),
      ties: ties(of: seat),
      files: HostSession.Files(landing: machine.landing(), drops: drops, fetches: fetches, source: .disk)
    )
    do throws(LinkError) {
      try await session.run()
    } catch {
      Log.sharing.notice("A session ended: \(String(describing: error), privacy: .public)")
    }
  }

  // What ties the session to this service: its end from here, what it reports, and its picture kept as it ends.
  private func ties(of seat: Seat) -> HostSession.Ties {
    let (number, key, showingPointer) = (seat.number, seat.link.peer, seat.showingPointer)
    let (paired, asksBefore) = (seat.paired, seat.asksBefore)
    return HostSession.Ties(
      ended: seat.ended,
      after: seat.previous
        .map(\.letGo)
        .map { letGo in { @Sendable in for await _ in letGo {} } },
      retire: { [weak self] capturing in
        guard let self else {
          await capturing.finish()
          return
        }
        await self.keep(capturing, for: key, showingPointer: showingPointer)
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
      soundGrant: seat.soundGrant
    )
  }
}
