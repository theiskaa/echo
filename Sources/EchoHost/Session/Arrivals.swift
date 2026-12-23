import EchoLink
import EchoWire
import Foundation

/// Files the viewer drops on this Mac, pastes, or sends to be kept, one transfer at a time, a later one waiting its
/// turn: each offer checked by ``DropGate``, the files received into a folder of Echo's own and kept once whole, a
/// pasted picture into memory; then dropped files put where the viewer let them go, as ``Placement`` says, pasted ones
/// on the clipboard and pasted where the focus is, and those sent to be kept saved in Downloads, in Echo, and put
/// nowhere; and the viewer told what became of them. A drop, or files sent to be kept, whose stream ends before its
/// last word is held, as ``HeldTransfers`` keeps it, for the viewer to take up on a later stream, and so is the last
/// word of one that ended; a paste never is, as one landing late could overwrite a newer copy here.
struct Arrivals {
  /// How a stream of files arriving begins: with an offer, or resuming a drop.
  enum Opening: Sendable {
    /// Files offered, from their start. A paste goes only while input never stopped, the viewer never let go and the
    /// screen never locked since its offer came: `since` holds the gate's turns and the locks posting knew of then; nil
    /// when it came while it couldn't go, as the screen was locked or the viewer couldn't control this Mac.
    case offer(FileOffer, since: (turns: Int, locks: Int)? = (0, 0))
    /// A drop the link cut, taken up.
    case resume(FileResume)
  }

  /// The viewer's key, which what is held goes by.
  let viewer: KeyHash
  /// What this Mac keeps of drops whose link was cut, across sessions.
  let keeper: HeldTransfers<HeldDrop>
  /// Where files arrive and go.
  let landing: Landing
  /// This Mac's input, which posts the drop in turn with the viewer's.
  let posting: Posting
  /// Whether the viewer may control this Mac now, and whether it is locked.
  let gate: InputGate
  /// Told the first item's name as it landed, and how many items were at the top, for the banner.
  let arrived: @Sendable (String, Int) async -> Void
  /// Time on the session's clock, which each transfer is timed by.
  let elapsed: @Sendable () -> Duration

  /// Takes each transfer the viewer offers or resumes until the session stops taking them.
  ///
  /// - Parameter openings: Each transfer's first message, on its stream.
  func take(_ openings: AsyncStream<(SideStream<FileMessage>, Opening)>) async {
    let line = OpeningLine<(SideStream<FileMessage>, Opening)>()
    await withDiscardingTaskGroup { group in
      group.addTask {
        await line.feed(from: openings)
      }
      while let (stream, opening) = await line.next() {
        switch opening {
        case .offer(let offer, let since):
          await begin(offer, since: since, on: stream)
        case .resume(let resume):
          await self.resume(resume, on: stream, before: line)
        }
        await stream.end()
      }
    }
  }

  // A new transfer from the viewer drops what it left, before the room is judged. Nothing new begins once the session
  // is handed over or ending, asked as the keeper begins it, so what is held stays as it is for the next.
  private func begin(
    _ offer: FileOffer,
    since: (turns: Int, locks: Int)?,
    on stream: SideStream<FileMessage>
  ) async {
    guard let ticket = await keeper.begin(viewer, while: { [gate] in gate.permits(.drops) }) else {
      Log.files.notice("A transfer was refused: the session isn't taking new ones")
      try? await stream.send(.refuse(.notAllowed))
      return
    }
    let kept = await take(offer, since: since, on: stream)
    await keeper.end(ticket, keeping: kept.map { ($0, offer) })
  }

  private func take(
    _ offer: FileOffer,
    since: (turns: Int, locks: Int)?,
    on stream: SideStream<FileMessage>
  ) async -> HeldDrop? {
    // A picture is held in memory: no folder is made for it, and the disk's room isn't its limit.
    let room = offer.purpose == .pastedPicture ? nil : landing.folder.room()
    if let refusal = DropGate.refusal(for: offer, mayDrop: gate.may(.drops), locked: gate.isLocked, room: room) {
      Log.files.notice("A transfer was refused: \(String(describing: refusal), privacy: .public)")
      try? await stream.send(.refuse(refusal))
      return nil
    }
    switch offer.purpose {
    case .dropped, .kept:
      return await drop(offer, on: stream)
    case .pastedFiles, .pastedPicture:
      // One offered while it couldn't go never goes, though it may by now: a lock or a loss of control it came in ends
      // as one that came after it does.
      guard let since else {
        Log.files.notice("A paste was refused: it came while it couldn't go")
        try? await stream.send(.failed(.cancelled))
        return nil
      }
      await paste(offer, since: since, on: stream)
      return nil
    // Turned away at the door: what is dragged out of the picture goes only from this Mac.
    case .dragged:
      return nil
    }
  }

  private func drop(_ offer: FileOffer, on stream: SideStream<FileMessage>) async -> HeldDrop? {
    // What is under the point now, as the person let go there, before the bytes take their time; files sent to be kept
    // were let go nowhere.
    let point = offer.purpose == .dropped ? await posting.point(offer.x, offer.y) : nil
    let spot = point.map(landing.spot)
    guard let arrival = landing.folder.arrival() else {
      try? await stream.send(.refuse(.cantUseFolder))
      return nil
    }
    do {
      try await stream.send(.accept)
    } catch {
      arrival.store.discard()
      return nil
    }
    Log.files.notice("A transfer began: \(offer.items, privacy: .public) items, \(offer.bytes, privacy: .public) bytes")
    let received = await FileReceiving.receive(offer, on: stream, into: arrival.store, elapsed: elapsed)
    return await land(received, offer, in: arrival.folder, point: point, spot: spot, on: stream)
  }

  // Takes up the drop held for this viewer that began with the resume's offer. The wait for one still under way, as a
  // drop still being placed, gives way to the next opening on the line, and one still under way once the wait is
  // over is never called gone, as the viewer would send it again and it would land twice.
  private func resume(
    _ resume: FileResume,
    on stream: SideStream<FileMessage>,
    before line: OpeningLine<(SideStream<FileMessage>, Opening)>
  ) async {
    // Not taken up on a session handed over or ending: it stays held for the next, and this stream just ends.
    guard gate.permits(.resumes) else {
      Log.files.notice("A resume was left for the next session")
      return
    }
    let (keeper, viewer, gate) = (keeper, viewer, gate)
    let found = await line.untilAnother {
      await keeper.take(viewer, offer: resume.offer, while: { gate.permits(.resumes) })
    }
    guard case .taken(let held, let ticket) = found else {
      // Nothing held: the viewer sends it afresh. Anything else is left as it is, for the viewer to come back to.
      guard case .gone = found, gate.permits(.resumes) else {
        Log.files.notice("A resume was left as it is: still under way, given up, or for the next session")
        return
      }
      Log.files.notice("A resume was refused: nothing is held")
      try? await stream.send(.refuse(.gone))
      return
    }
    let kept = await goOn(with: held, resume, on: stream, before: line)
    await keeper.end(ticket, keeping: kept.map { ($0, resume.offer) })
  }

  // A held drop: its last word said again, or what arrived of it gone on with, judged again as an offer is, with only
  // what is still to come needing room. A refusal a resume can't carry, as for a folder that can't be used, says gone,
  // which is then true. Reading back what arrived gives way to a cancel told this way, and to the next opening on the
  // line, which then finds what arrived held as it was.
  private func goOn(
    with held: HeldDrop,
    _ resume: FileResume,
    on stream: SideStream<FileMessage>,
    before line: OpeningLine<(SideStream<FileMessage>, Opening)>
  ) async -> HeldDrop? {
    let offer = resume.offer
    switch held {
    case .landed(let landing):
      try? await stream.send(.landed(landing))
      return held
    case .failed(let failure):
      try? await stream.send(.failed(failure))
      return held
    case .partial(let partial, let folder, let point, let spot):
      let refusal = DropGate.refusal(
        for: offer,
        mayDrop: gate.may(.resumes),
        locked: gate.isLocked,
        room: landing.folder.room(),
        written: partial.written
      )
      guard refusal == nil, let adopted = landing.adopt(folder) else {
        // Handed over or ending while the keeper gave it, or since: it goes back untouched, for the next session.
        // Asked after the refusal, as a session that is shut never opens again.
        guard gate.permits(.resumes) else {
          Log.files.notice("A resume was left for the next session")
          return held
        }
        let refused = refusal.flatMap { resume.allows($0) ? $0 : nil } ?? .gone
        Log.files.notice("A resume was refused: \(String(describing: refused), privacy: .public)")
        try? await stream.send(.refuse(refused))
        held.discard()
        return nil
      }
      let (item, offset) = partial.held
      Log.files.notice("A transfer resumed at item \(item, privacy: .public), \(offset, privacy: .public) bytes in")
      let received = await FileReceiving.resume(
        partial.moved(to: adopted.store),
        on: stream,
        until: { await line.another() },
        elapsed: elapsed
      )
      return await land(received, offer, in: adopted.folder, point: point, spot: spot, on: stream)
    }
  }

  // What became of a drop's receive: whole, it is put where the viewer let it go, or saved where files sent to be kept
  // go, and remembered by its landing; whole but not all kept, nothing of it is handed over, as an item left where it
  // arrived goes with the session's folder, and it is remembered as not written, those kept staying kept; cut, its
  // folder moves out of the session's to be held; failed, it is remembered so.
  private func land(
    _ received: FileArrival,
    _ offer: FileOffer,
    in folder: URL,
    point: CGPoint?,
    spot: DropSpot?,
    on stream: SideStream<FileMessage>
  ) async -> HeldDrop? {
    switch received {
    case .arrived(let roots):
      guard let first = roots.first else {
        return nil
      }
      // Out of the session's folder before anything is handed over: an app that takes a drop holds only its path.
      let kept = landing.folder.keep(roots.map { folder.appending(path: $0) })
      guard kept.isWhole else {
        Log.files.notice("A transfer couldn't all be kept: \(kept.left.count, privacy: .public) items left")
        try? await stream.send(.failed(.couldntWrite))
        return .failed(.couldntWrite)
      }
      let items = kept.moved
      let (outcome, name) =
        offer.purpose == .kept ? await saveSent(items, first) : await place(items, first, spot: spot, point: point)
      Log.files.notice("A transfer arrived: \(String(describing: outcome), privacy: .public)")
      let landed = FileLanding(outcome: outcome, name: name)
      try? await stream.send(.landed(landed))
      await arrived(name, roots.count)
      return .landed(landed)
    case .cut(let partial):
      Log.files.notice("A transfer was cut short")
      guard let moved = landing.hold(folder) else {
        partial.store.discard()
        return nil
      }
      return .partial(partial.moved(to: moved.store), folder: moved.folder, point: point, spot: spot)
    case .failed(let failure):
      Log.files.notice("A transfer ended before it arrived")
      return .failed(failure)
    case .refused:
      return nil
    }
  }

  // Pasted: files received into a folder of Echo's own, a picture into memory; then, once whole, put on the clipboard
  // and pasted with ⌘V where the focus is, as one step in turn with the viewer's input (``Posting/paste``). Only a
  // paste of files shows on the banner: a picture only changes the clipboard, as pasted text does. A paste goes only
  // while the viewer still controls this Mac, with no let go, lock or stop since its offer came, asked again as it is
  // written: otherwise what came is thrown away, as it could overwrite a newer copy, and the viewer hears so.
  private func paste(
    _ offer: FileOffer,
    since: (turns: Int, locks: Int),
    on stream: SideStream<FileMessage>
  ) async {
    guard let (store, pasted) = into(offer) else {
      try? await stream.send(.refuse(.cantUseFolder))
      return
    }
    do {
      try await stream.send(.accept)
    } catch {
      store.discard()
      return
    }
    Log.files.notice("A paste began: \(offer.items, privacy: .public) items, \(offer.bytes, privacy: .public) bytes")
    let received = await FileReceiving.receive(offer, on: stream, into: store, elapsed: elapsed)
    guard case .arrived(let roots) = received, let first = roots.first else {
      if case .cut = received {
        store.discard()
      }
      Log.files.notice("A paste ended before it arrived")
      return
    }
    // Made ready before its turn, so the input behind it never waits on a picture made a PNG; one that can't be fails
    // without a turn.
    guard let ready = await pasted(roots) else {
      Log.files.notice("A pasted picture couldn't be made a PNG")
      try? await stream.send(.failed(.badEntry))
      return
    }
    let (gate, posting) = (gate, posting)
    let goes: @Sendable () -> Bool = {
      let lock = posting.lockState()
      return gate.lasts(.pastes, since: since.turns) && !lock.locked && lock.locks == since.locks
    }
    if let failure = await posting.paste(ready, goes) {
      // Thrown away where they arrived once cancelled. Files moved to the kept folder already, as for a paste stopped
      // as they were kept, written but not pasted, or whose write failed, stay there like any kept, until ``Keeping``
      // says they are stale.
      if failure == .cancelled {
        store.discard()
      }
      Log.files.notice("A paste didn't go: \(String(describing: failure), privacy: .public)")
      try? await stream.send(.failed(failure))
      return
    }
    Log.files.notice("A paste was pasted")
    try? await stream.send(.landed(FileLanding(outcome: .onClipboard, name: first)))
    if offer.purpose == .pastedFiles {
      await arrived(first, roots.count)
    }
  }

  // Where a paste is written, and what it is once whole, made ready before its turn: a picture in memory, made a PNG
  // then, nil when it can't be; or files in a folder of their own, kept out of the session's folder in its turn, before
  // they go on the clipboard, only when every one moved there, as one left where it arrived goes with the session's
  // folder; nil otherwise, which ends the paste as not written (``Posting/paste``). Nil when no folder could be made.
  private func into(
    _ offer: FileOffer
  ) -> (store: FileStore, pasted: @Sendable ([String]) async -> (@Sendable () -> ClipboardFiles?)?)? {
    guard offer.purpose == .pastedFiles else {
      let picture = HeldPicture(expecting: offer.bytes)
      return (
        picture.store,
        { _ in
          guard let png = await Self.png(of: picture) else {
            return nil
          }
          return { .picture(png) }
        }
      )
    }
    guard let arrival = landing.folder.arrival() else {
      return nil
    }
    let keep = landing.folder.keep
    return (
      arrival.store,
      { roots in
        {
          let kept = keep(roots.map { arrival.folder.appending(path: $0) })
          return kept.isWhole ? .files(kept.moved) : nil
        }
      }
    )
  }

  // A picture made a PNG away from the session's tasks and the input's turns, as a large one takes a while.
  @concurrent private static func png(of picture: HeldPicture) async -> Data? {
    HeldPicture.png(from: picture.bytes)
  }

  // Saved where files sent to be kept go, and put nowhere: no drop, no paste. What couldn't be saved there is shown
  // where it waits, so it isn't lost. Saved where it can't be told for sure, as in a folder renamed meanwhile, they are
  // saved still, under the name they were sent by.
  private func saveSent(_ items: [URL], _ first: String) async -> (FileOutcome, String) {
    let sent = landing.saveSent(items)
    guard sent.isWhole else {
      await landing.folder.reveal(sent.left)
      return (.shown, sent.left.first?.lastPathComponent ?? first)
    }
    return (.saved, sent.moved.first?.lastPathComponent ?? first)
  }

  // Dropped where the viewer let go, else saved into the folder there, else shown where it arrived. Of a save that
  // failed part-way only what is left is shown, and one of those is named.
  private func place(_ items: [URL], _ first: String, spot: DropSpot?, point: CGPoint?) async -> (FileOutcome, String) {
    await gate.released()
    let controlling = gate.allows(.placing)
    let now = point.map(landing.spot)
    var placement = Placement.first(at: spot, now: now, controlling: controlling)
    let still = now == spot
    Log.files.notice(
      """
      Let go on \(spot?.kind ?? "no screen", privacy: .public), still there \(still, privacy: .public), \
      controlling \(controlling, privacy: .public): \(placement.logged, privacy: .public)
      """
    )
    if placement == .post, let point {
      if await posting.drop(items, point) {
        return (.dropped, first)
      }
      placement = Placement.instead(of: spot)
    }
    var left = items
    if case .save(let folder) = placement {
      let saved = landing.save(items, folder)
      guard !saved.isWhole else {
        return (.saved, saved.moved.first?.lastPathComponent ?? first)
      }
      left = saved.left
    }
    await landing.folder.reveal(left)
    return (.shown, left.first?.lastPathComponent ?? first)
  }
}
