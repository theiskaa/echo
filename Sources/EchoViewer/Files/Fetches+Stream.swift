import EchoLink
import EchoWire
import Foundation

// One fetch on a stream of its own: asked for, answered, taken as it comes, and put in place once whole.
extension Fetches {
  // Opens a stream for the fetch and takes what comes on it, then lets the stream go.
  func transfer(_ wanted: FetchWanted, on link: Link) async -> FetchReport.Stage {
    guard !isCancelled, let fetch = FileFetch(id: wanted.id) else {
      return .ended(.failed(.cancelled))
    }
    let stream: SideStream<FileMessage>
    do {
      stream = try await link.openFileStream()
    } catch .notOpened {
      return .ended(.notOpened)
    } catch {
      return .ended(.dropped)
    }
    let ended = await take(wanted, fetch, on: stream)
    await stream.end()
    return ended
  }

  // Opens a stream that resumes a cut fetch, once what is still to come fits here, and takes the rest of it, then
  // lets the stream go. One the shared Mac no longer holds ends as the link that cut it.
  func transfer(_ held: FetchHeld, on link: Link) async -> FetchReport.Stage {
    let still = held.offer.bytes - min(held.partial.written, held.offer.bytes)
    let room = bringing.folder.room()
    if case .folder = held.into, !(room.map { Room.fits(still, in: $0) } ?? false) {
      held.partial.store.discard()
      return .ended(.failed(.noRoom))
    }
    guard let stream = try? await link.openFileStream() else {
      return keep(held)
    }
    let ended = await take(held, on: stream)
    await stream.end()
    return ended == .ended(.refused(.gone)) ? .ended(.dropped) : ended
  }

  private func take(_ held: FetchHeld, on stream: SideStream<FileMessage>) async -> FetchReport.Stage {
    guard let resume = FileResume(offer: held.offer) else {
      held.partial.store.discard()
      return .ended(.failed(.badEntry))
    }
    do {
      try await stream.send(.resume(resume))
    } catch {
      return keep(held)
    }
    let pause = pause
    let arrival = await FileReceiving.resume(
      held.partial,
      on: stream,
      cancelling: { [weak self] cancel in self?.cancelling(cancel) },
      lingering: { try? await pause(FileGrace.lingering) },
      progress: { [weak self] taken in self?.took(taken, of: held.wanted) },
      elapsed: elapsed
    )
    return await arrived(arrival, held.wanted, held.offer, held.into, on: stream)
  }

  // Keeps a cut fetch, as it stood, to be taken up again; one the person cancelled meanwhile ends.
  private func keep(_ held: FetchHeld) -> FetchReport.Stage {
    guard queue.withLock({ $0.keep(held) }) else {
      held.partial.store.discard()
      return .ended(.failed(.cancelled))
    }
    return .paused(taken: held.partial.written, of: held.wanted.bytes)
  }

  private func take(_ wanted: FetchWanted, _ fetch: FileFetch, on stream: SideStream<FileMessage>) async
    -> FetchReport.Stage
  {
    do {
      try await stream.send(.fetch(fetch))
    } catch {
      return .ended(.dropped)
    }
    switch await answer(on: stream) {
    case .message(.offer(let offer)):
      return await receive(offer, wanted, on: stream)
    case .message(.refuse(let refusal)):
      return .ended(.refused(refusal))
    case .message(.failed(let failure)):
      return .ended(.failed(failure))
    case .message(nil), .dropped:
      return .ended(.dropped)
    case .message:
      try? await stream.send(.failed(.badEntry))
      return .ended(.failed(.badEntry))
    case .cancelled:
      return .ended(.failed(.cancelled))
    case .late:
      return .ended(.notOpened)
    }
  }

  // The first answer, raced against the person's cancel and the time it is given. On a cancel the other Mac is told,
  // and its read is left to come back, as the other Mac ends its side once told, for as long as it is given, as
  // `FileReceiving` does. A read cut short gives up a stream that is ended right after.
  private func answer(on stream: SideStream<FileMessage>) async -> FetchAnswer {
    let (cancels, cancel) = AsyncStream<Void>.makeStream()
    cancelling { cancel.yield() }
    let pause = pause
    let answer = await withTaskGroup(of: FetchAnswer.self) { group in
      group.addTask {
        do {
          return .message(try await stream.next())
        } catch {
          return .dropped
        }
      }
      group.addTask {
        for await _ in cancels {
          return .cancelled
        }
        return .dropped
      }
      group.addTask {
        try? await pause(Self.answerWithin)
        return .late
      }
      let first = await group.next() ?? .dropped
      cancel.finish()
      if case .cancelled = first {
        try? await stream.send(.failed(.cancelled))
        try? await stream.finish()
        group.addTask {
          try? await pause(FileGrace.lingering)
          return .late
        }
        // Whichever ends first of the read, the time to answer and the time given; what is left of the race is over.
        _ = await group.next()
      }
      group.cancelAll()
      return first
    }
    queue.withLock { $0.answered() }
    return answer
  }

  // The other Mac's offer, checked against what it offered; then what comes, kept and put in place.
  private func receive(
    _ offer: FileOffer,
    _ wanted: FetchWanted,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    // A picture, or one picture file this device takes as one, is held in memory, never written where files arrive.
    let picture: Bool
    switch wanted.taken {
    case .copied(let offered): picture = offer.purpose == .pastedPicture || bringing.alone.takesAsPicture(offered)
    case .dragged: picture = false
    }
    let room = picture ? nil : bringing.folder.room()
    let answer =
      switch wanted.taken {
      case .copied(let offered): TakeGate.answer(to: offer, offered: offered, room: room, held: picture)
      case .dragged(let drag, _): TakeGate.answer(to: offer, dragged: drag, room: room)
      }
    let wanted = wanted.begun(with: offer)
    switch answer {
    case .take:
      break
    case .refuse(let refusal):
      try? await stream.send(.refuse(refusal))
      return .ended(.refused(refusal))
    case .fail(let failure):
      try? await stream.send(.failed(failure))
      return .ended(.failed(failure))
    }
    guard !isCancelled else {
      try? await stream.send(.failed(.cancelled))
      return .ended(.failed(.cancelled))
    }
    let into: FetchInto
    if picture {
      into = .memory(HeldPicture(expecting: offer.bytes))
    } else if let arrival = bringing.folder.arrival() {
      into = .folder(arrival.store, arrival.folder)
    } else {
      try? await stream.send(.refuse(.cantUseFolder))
      return .ended(.refused(.cantUseFolder))
    }
    do {
      try await stream.send(.accept)
    } catch {
      into.store.discard()
      return .ended(.dropped)
    }
    let pause = pause
    let arrival = await FileReceiving.receive(
      offer,
      on: stream,
      into: into.store,
      cancelling: { [weak self] cancel in self?.cancelling(cancel) },
      lingering: { try? await pause(FileGrace.lingering) },
      progress: { [weak self] taken in self?.took(taken, of: wanted) },
      elapsed: elapsed
    )
    return await arrived(arrival, wanted, offer, into, on: stream)
  }

  // What came: whole, kept and put in place; cut, kept with what came of it, to be taken up.
  private func arrived(
    _ arrival: FileArrival,
    _ wanted: FetchWanted,
    _ offer: FileOffer,
    _ into: FetchInto,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    switch (arrival, into) {
    case (.arrived(let roots), .memory(let held)) where offer.purpose == .pastedPicture:
      return await land(picture: held.bytes, named: roots.first ?? offer.name, since: wanted.since, on: stream)
    case (.arrived(let roots), .memory(let held)):
      return await land(file: held.bytes, roots: roots, named: offer.name, since: wanted.since, on: stream)
    case (.arrived(let roots), .folder(let store, let folder)):
      let files = roots.map { folder.appending(path: $0) }
      if case .dragged(let drag, let delivery) = wanted.taken {
        return await place(files, roots: roots, arrivedIn: store, of: drag, by: delivery, on: stream)
      }
      guard bringing.alone.putsFilesOnClipboard else {
        return await save(files, arrivedIn: store, on: stream)
      }
      return await land(files: files, named: roots.first ?? offer.name, since: wanted.since, on: stream)
    case (.failed(let failure), _):
      return .ended(.failed(failure))
    case (.refused(let refusal), _):
      return .ended(.refused(refusal))
    case (.cut(let partial), _):
      guard case .copied = wanted.taken else {
        partial.store.discard()
        return .ended(.dropped)
      }
      return keep(FetchHeld(wanted: wanted, offer: offer, into: into, partial: partial))
    }
  }

  // Files whole: kept out of the visit's folder, then on the clipboard, or shown in Finder when something was copied
  // here since or the clipboard can't be written, and the other Mac told which; nowhere once they are no longer
  // wanted. When any couldn't be kept, none is handed over, as one left where it arrived goes with the visit's folder:
  // both Macs hear they couldn't be written. What was kept stays kept either way.
  private func land(
    files: [URL],
    named first: String,
    since: Int,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    let kept = bringing.folder.keep(files)
    guard kept.isWhole else {
      try? await stream.send(.failed(.couldntWrite))
      return .ended(.failed(.couldntWrite))
    }
    let outcome: FileOutcome
    switch await bringing.copy(.files(kept.moved), since, claim) {
    case .placed:
      outcome = .onClipboard
    case .newerHere, .unavailable:
      // Shown in Finder only while the fetch still claims its place, as on the clipboard.
      guard claim() else {
        try? await stream.send(.failed(.cancelled))
        return .ended(.failed(.cancelled))
      }
      await bringing.folder.reveal(kept.moved)
      outcome = .shown
    case .withdrawn:
      try? await stream.send(.failed(.cancelled))
      return .ended(.failed(.cancelled))
    }
    let landing = FileLanding(outcome: outcome, name: first)
    try? await stream.send(.landed(landing))
    return .ended(.landed(landing))
  }

  // A drag's items whole: each moved to the place the drop gave its promise, and the other Mac told it was saved, or
  // that it wasn't when any item asked for couldn't go there. What came must be the items offered, by name and in
  // order, and the fetch must still claim its place, as a cancel comes too late only from then, or nothing of it is
  // placed, and what came goes at once.
  private func place(
    _ files: [URL],
    roots: [String],
    arrivedIn store: FileStore,
    of drag: DragOffered,
    by delivery: DragDelivery,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    guard roots == drag.items.map(\.name) else {
      store.discard()
      try? await stream.send(.failed(.badEntry))
      return .ended(.failed(.badEntry))
    }
    guard claim() else {
      store.discard()
      try? await stream.send(.failed(.cancelled))
      return .ended(.failed(.cancelled))
    }
    guard let placement = await delivery.deliver(files) else {
      try? await stream.send(.failed(.couldntWrite))
      return .ended(.failed(.couldntWrite))
    }
    let told: FileMessage =
      placement.isWhole ? .landed(FileLanding(outcome: .saved, name: placement.first)) : .failed(.couldntWrite)
    try? await stream.send(told)
    return .placed(placement)
  }

  // One picture file whole: only the file offered, by its name, and only the picture made afresh of it goes on the
  // clipboard; one too large to make here says so, and anything else is a bad entry.
  private func land(
    file: Data,
    roots: [String],
    named name: String,
    since: Int,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    let made = roots == [name] ? PictureFile.png(from: file) : .unreadable
    switch made {
    case .png(let picture):
      return await land(picture: picture, named: name, since: since, on: stream)
    case .tooBig:
      try? await stream.send(.failed(.couldntWrite))
      return .tooBig
    case .unreadable:
      try? await stream.send(.failed(.badEntry))
      return .ended(.failed(.badEntry))
    }
  }

  // A picture whole: on the clipboard as the PNG it must be, unless something was copied here since, the clipboard
  // can't be written now, or it is no longer wanted there, when it has nowhere else to go; never kept. The other Mac is
  // told it was cancelled, so it offers the copy again at the next let go.
  private func land(
    picture: Data,
    named first: String,
    since: Int,
    on stream: SideStream<FileMessage>
  ) async -> FetchReport.Stage {
    guard HeldPicture.isPNG(picture) else {
      try? await stream.send(.failed(.badEntry))
      return .ended(.failed(.badEntry))
    }
    let left: FetchReport.Stage
    switch await bringing.copy(.picture(picture), since, claim) {
    case .placed:
      let landing = FileLanding(outcome: .onClipboard, name: first)
      try? await stream.send(.landed(landing))
      return .ended(.landed(landing))
    case .newerHere:
      left = .leftOffClipboard
    case .unavailable:
      left = .clipboardAway
    case .withdrawn:
      left = .ended(.failed(.cancelled))
    }
    try? await stream.send(.failed(.cancelled))
    return left
  }

  /// Takes the clipboard for the fetch under way, or the folder it is saved in, just before it is written there: false
  /// once the person cancelled it or a newer copy took its place, and from then on a cancel comes too late.
  nonisolated var claim: @Sendable () -> Bool {
    { [weak self] in self?.queue.withLock { $0.claim() } ?? false }
  }

  private nonisolated var isCancelled: Bool {
    queue.withLock { $0.isCancelled }
  }

  // A cancel that came before the receiver could be told is passed on at once.
  private nonisolated func cancelling(_ cancel: @escaping @Sendable () -> Void) {
    if queue.withLock({ $0.cancelling(cancel) }) {
      cancel()
    }
  }

  private nonisolated func took(_ taken: UInt64, of wanted: FetchWanted) {
    if let moved = queue.withLock({ $0.took(taken, of: wanted) }) {
      report(moved)
    }
  }
}
