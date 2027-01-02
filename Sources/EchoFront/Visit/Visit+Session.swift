import EchoLink
import EchoViewer
import EchoWire

/// A visit's sessions, one after another: each made, told what this device asks, and heard until its link ends.
extension Visit {
  // What a session tells the visit, in the order it came.
  private enum Update {
    case state(ViewerState)
    case copied(ClipboardText)
    case nothingCopied(NothingCopied)
    case offered(FilesOffered, Fetches.Session)
    case dragged(DragOffered, Fetches.Session)
    case pointerShape(PointerShape)
    case focus(Focus)
    // The newest pace waits in its box, so paces said faster than they are heard never pile up.
    case keyRepeat(NewestPace)
    case refused(SystemAction)
    case things(ThingsHeard)
    case tailnetMacs(KeyHash, [TailnetMac])
    // The visit offers the session's picture to the surface again.
    case placeAgain
  }

  // One session while the visit hears it: whose it is, its own way to the picture, and how a placed picture asks to be
  // drawn again.
  private struct Hearing {
    let serial: Int
    let opening: Int
    let session: ViewerSession
    let gate: PictureGate
    // Kept for the visit's whole attempt, so an offer that comes as it is left still reaches its fetches, and text
    // copied there is judged against this visit's let go, never the next one's.
    let fetches: Fetches?
    let input: VisitInput?
    let redraws: AsyncStream<Void>.Continuation
  }

  // Runs the visit's sessions from now, until it ends by itself or is left. One paused a moment ago closes its link at
  // once and is waited for first, so its files are sent on one link at a time.
  func start(after paused: Task<Void, Never>? = nil) {
    guard let visit = state.opened else {
      return
    }
    sessions?.cancel()
    paused?.cancel()
    let clock = clock
    let loop = VisitLoop(rule: front.rule, pause: { try await clock.sleep(for: $0) }, now: clock.elapsed())
    // Unstructured: a visit lasts until it ends by itself or the person disconnects, which cancels it.
    sessions = Task { [weak self] in
      await paused?.value
      let ending = await loop.run(
        isCurrent: { self?.state.isCurrent(visit.serial) ?? false },
        attempt: { await self?.attempt(visit.serial, over: $0) },
        watched: { self?.state.watched },
        pausing: { wasIn in
          self?.state.retry(from: wasIn)
          self?.redraw()
        }
      )
      let store = self?.front.store
      guard let ending, let routes = await store?.routes(at: visit.address, key: self?.state.opened?.key), let self,
        self.state.isCurrent(visit.serial)
      else {
        return
      }
      self.state.routesRead(any: !routes.isEmpty)
      self.end(ending)
    }
  }

  // One session, from its link to its end, on the standby the last one handed over if it did; nil when the visit was
  // cancelled meanwhile. It dials the Mac as the visit knows it by now, so a reconnect expects the key that let this
  // device in.
  private func attempt(_ serial: Int, over standby: Link?) async -> SessionEnd? {
    // Made before the visit is asked after, as the person may leave it meanwhile.
    var renderer = renderer
    if renderer == nil {
      renderer = await front.surface.renderer()
    }
    guard let visit = state.opened, visit.serial == serial else {
      standby?.discard()
      return nil
    }
    self.renderer = renderer
    let (updates, report) = AsyncStream<Update>.makeStream()
    let session = makeSession(reporting: report)
    let fetches = files?.fetches
    let input = input
    hold(session)
    ask(session)
    state.startSession()
    guard let renderer, let gate else {
      standby?.discard()
      end(.cantDraw)
      return nil
    }
    // A gate of the session's own, within the visit's, shut as it ends: a session a standby took over from never draws
    // over the picture of the one after it. Where the surface stands its layer over each generation's part of the
    // display, the gate lets a generation through only once the layer stands there.
    let sessionGate = PictureGate(within: gate, byGeneration: front.surface.started != nil)
    self.sessionGate = sessionGate
    // The session's pictures are numbered afresh from here, whatever display is chosen or asked for after.
    front.surface.sessionPictures?()
    placed = nil
    placeAgain = { report.yield(.placeAgain) }
    defer {
      sessionGate.shut()
      if self.sessionGate === sessionGate {
        self.sessionGate = nil
        placeAgain = nil
      }
    }
    let (redrawAsks, askRedraw) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    let hearing = Hearing(
      serial: serial,
      opening: visit.opening,
      session: session,
      gate: sessionGate,
      fetches: fetches,
      input: input,
      redraws: askRedraw
    )
    await session.show(with: sessionGate.sink(renderer))
    async let running = Self.run(session, visit, over: standby, report: report) { [weak self] code in
      await self?.confirm(serial, code) ?? false
    }
    async let redrawn: Void = Self.redrawPlaced(session, asked: redrawAsks)
    for await update in updates {
      await hear(update, in: hearing)
    }
    // The last placement's redraw is drawn before the session's gate shuts, even once its link has ended.
    askRedraw.finish()
    await redrawn
    let end = await running
    guard !Task.isCancelled else {
      if case .handedOver(let next, _) = end {
        next.discard()
      }
      return nil
    }
    return end
  }

  // The session under way gives way to the next, or to none, and what its link carried is kept.
  func hold(_ next: ViewerSession?) {
    state.sessionGaveWay(session?.tally)
    session = next
    changeNamed { $0.sessionChanged() }
  }

  // A session of the visit, which reports all it hears in one order.
  private func makeSession(reporting report: AsyncStream<Update>.Continuation) -> ViewerSession {
    // Only a front end that draws the other Mac's pointer itself hears its shape.
    let shapes: @Sendable (PointerShape) -> Void = { report.yield(.pointerShape($0)) }
    let focuses: @Sendable (Focus) -> Void = { report.yield(.focus($0)) }
    // Only a front end that can't read Tailscale itself asks for the tailnet's Macs.
    let tailnets: @Sendable (KeyHash, [TailnetMac]) -> Void = { report.yield(.tailnetMacs($0, $1)) }
    let paces = NewestPace()
    let facts = front.facts()
    return ViewerSession(
      identity: front.identity,
      name: state.macs(facts).thisDevice,
      device: facts.here.viewer,
      store: front.store,
      clock: clock,
      copied: { report.yield(.copied($0)) },
      nothingCopied: { report.yield(.nothingCopied($0)) },
      offered: { report.yield(.offered($0, $1)) },
      dragged: { report.yield(.dragged($0, $1)) },
      pointerShape: front.surface.pointerShape.map { _ in shapes },
      focus: front.surface.focus.map { _ in focuses },
      keyRepeat: {
        if paces.put($0) {
          report.yield(.keyRepeat(paces))
        }
      },
      refused: { report.yield(.refused($0)) },
      things: { report.yield(.things($0)) },
      tailnetMacs: front.tailnetMacs.map { _ in tailnets },
      transfers: files?.transfers,
      fetches: files?.fetches,
      displays: state.displaysBefore,
      soundOutput: front.soundOutput,
      dial: front.dial,
      awake: front.awake,
      report: { report.yield(.state($0)) }
    )
  }

  // A new session is asked what the visit and this device ask of every one.
  private func ask(_ session: ViewerSession) {
    session.showStats(state.showsStats)
    session.showPicture(state.sight)
    if let frameCap {
      session.cap(frameCap)
    }
    if focusWanted {
      session.wantFocus(true)
    }
    if let screenQuiet {
      session.sleepScreen(after: screenQuiet)
    }
    session.soundNetwork(soundNetwork)
  }

  private nonisolated static func run(
    _ session: ViewerSession,
    _ visit: VisitOpened,
    over standby: Link?,
    report: AsyncStream<Update>.Continuation,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async -> SessionEnd {
    defer { report.finish() }
    return await session.connect(
      to: visit.address,
      called: visit.name,
      expecting: visit.key,
      answered: visit.answered,
      invite: visit.invite,
      over: standby
    ) { code in
      await confirm(code)
    }
  }

  // Draws the session's newest picture again each time a placement asks, in a task of its own, so what the session
  // says next, such as where the Mac's focus moved, is heard without waiting on the render queue; asks that come while
  // one draws are drawn once, after it.
  private nonisolated static func redrawPlaced(_ session: ViewerSession, asked: AsyncStream<Void>) async {
    for await _ in asked {
      await session.redraw()
    }
  }

  // Does what one thing a session said asks. What a session left behind says changes nothing here, but for a copy the
  // visit just left may still write.
  private func hear(_ update: Update, in hearing: Hearing) async {
    let isCurrent = state.isCurrent(hearing.serial)
    switch update {
    case .state(let reported):
      guard isCurrent else {
        return
      }
      apply(reported)
      await place(reported, in: hearing)
    case .copied(let text):
      copiesHeard += isCurrent ? 1 : .zero
      if isCurrent {
        bringAnswered()
      }
      if isCurrent {
        hearing.fetches?.textCopied()
      }
      guard state.writesCopy(from: hearing.opening) else {
        return
      }
      hearing.input?.write(text, asMade: isCurrent && front.bringAlone.asMade)
    case .nothingCopied(let nothing):
      // Only the answer to the newest let go sent, now, as a Bring since sends a newer one.
      guard hearing.session.answersNewest(nothing) else {
        return
      }
      hearing.fetches?.nothingCopied()
      if isCurrent {
        bringFoundNothing()
      }
    case .offered(let offered, let session):
      copiesHeard += isCurrent ? 1 : .zero
      if isCurrent {
        bringAnswered()
      }
      hearing.fetches?.offer(
        offered,
        from: session,
        writes: state.writesCopy(from: hearing.opening),
        holding: isCurrent ? hearing.input?.holding : nil
      )
    case .dragged(let drag, let session):
      // A drag is the person's act under the press they still hold, so it goes only to the visit on screen.
      guard isCurrent, let fetches = hearing.fetches else {
        return
      }
      front.surface.dragOut(drag) { delivery in fetches.fetch(drag: drag, from: session, delivery: delivery) }
    case .pointerShape(let shape):
      if isCurrent {
        front.surface.pointerShape?(shape)
      }
    case .focus(let focus):
      if isCurrent {
        front.surface.focus?(focus)
      }
    case .keyRepeat(let paces):
      if let pace = paces.take(), isCurrent {
        front.surface.keyRepeat(pace)
      }
    case .refused(let action):
      if isCurrent {
        refused(action)
      }
    case .things(let heard):
      if isCurrent {
        hear(heard)
      }
    case .tailnetMacs(let key, let macs):
      // Only the visit on screen keeps a list: a session left to finish its clipboard can't bring back one dropped.
      if isCurrent {
        front.tailnetMacs?(key, macs)
      }
    case .placeAgain:
      if isCurrent, case .connected(let watching) = state.phase {
        await place(.connected(watching), in: hearing)
      }
    }
  }

  // A picture the Mac started is placed on the surface, once, before its generation is let through and drawn. One the
  // surface doesn't place, of a display other than the one it shows, never goes, nor does any other until one is
  // placed, and it is offered again if it comes again. Nor does one started for a viewport older than the newest of a
  // display switch, even of the display switched to: the zoom settles only on the start of the viewport asked last.
  private func place(_ reported: ViewerState, in hearing: Hearing) async {
    guard case .connected(let watching) = reported, let stream = watching.stream, !stream.startsSamePicture(as: placed),
      let started = front.surface.started
    else {
      return
    }
    guard state.answersSwitch(stream) else {
      placed = nil
      hearing.gate.hold()
      return
    }
    placed = stream
    let stands = await started(stream)
    // Another display asked for meanwhile holds the gate: this generation never opens it again.
    guard placed == stream else {
      return
    }
    guard stands else {
      // The Mac shows another display than the surface does: none of its pictures go until it shows that one.
      placed = nil
      hearing.gate.hold()
      return
    }
    let size = PictureSize(width: Int(stream.width), height: Int(stream.height))
    hearing.gate.letThrough(stream.generation, size: size)
    hearing.redraws.yield()
  }

  // The visit takes in where a session has got to, and the front end hears what that brought.
  private func apply(_ update: ViewerState) {
    let facts = front.facts()
    guard let heard = state.heard(update, keptDisplays: facts.keptDisplays) else {
      return
    }
    if let picture = heard.firstPicture {
      front.firstPicture?(picture)
    }
    if let choiceID = heard.cameOnStage {
      front.opened(choiceID)
    }
    if heard.tookControl {
      hasControl()
    }
    if let ask = heard.ask {
      show(ask)
    }
    if heard.askPictureAgain {
      retryPicture()
    }
    if state.knowsShownDisplay {
      files?.transfers.displayKnown()
    }
    let name = state.macs(facts).name.inSentence
    // The Mac saying it couldn't read what was copied answers a bring as a copy does, so what it offers after was not
    // asked for.
    if heard.clipboardUnread || heard.filesUnread {
      copiesHeard += 1
      bringAnswered()
      files?.fetches.nothingCopied()
    }
    if heard.clipboardUnread {
      showNote(ViewerWords.clipboardNotAllowed(name))
    }
    if heard.filesUnread {
      showNote(ViewerWords.filesUnreadable(name))
    }
    if heard.soundAsked {
      showNote(ViewerWords.soundAsking(name))
    }
    if heard.soundRefused {
      showNote(ViewerWords.soundRefused(name))
    }
    redraw()
    if heard.gotIn {
      front.changed()
    }
  }

  // An action the other device couldn't carry out is said once a visit, as nothing happened there.
  private func refused(_ action: SystemAction) {
    let name = state.macs(front.facts()).name.inSentence
    guard let note = ViewerWords.actionOff(action, on: name), state.refused(action) else {
      return
    }
    showNote(note)
    redraw()
  }
}
