import EchoWire
import Foundation

extension FileReceiving {
  /// One transfer's receiver: each message the stream hands it, checked, written, and its credit given back.
  struct Receiver {
    // What a read came to: the stream's next message, nil at its end, or the transfer over.
    private enum Read {
      case message(FileMessage?)
      case over(FileArrival)
    }

    // What taking a message came to: written, with what went wrong if anything did, or the transfer over.
    private enum Step {
      case written(FileFailure?)
      case over(FileArrival)
    }

    let stream: SideStream<FileMessage>
    let ask: AsyncStream<Void>.Continuation
    var heard: AsyncStream<Heard>.Iterator
    let progress: @Sendable (UInt64) -> Void
    // Whether a read was asked for that hasn't come back.
    var asking = false
    // What was taken so far, and where it is written.
    var kept: PartialArrival
    // The resume this Mac said where it stands in, until the sender says where it goes on from.
    var resumed: FileResume?
    var credit = SideCredit()
    var times = FileTimes()
    var writing: FileWrite?
    // The block arriving, from its header until its last slice is taken.
    var block: FileUnpacking?

    init(
      _ kept: PartialArrival,
      resumed: FileResume?,
      stream: SideStream<FileMessage>,
      ask: AsyncStream<Void>.Continuation,
      heard: AsyncStream<Heard>.Iterator,
      progress: @escaping @Sendable (UInt64) -> Void
    ) {
      self.kept = kept
      self.resumed = resumed
      self.stream = stream
      self.ask = ask
      self.heard = heard
      self.progress = progress
    }

    mutating func run() async -> FileArrival {
      while true {
        let waited = ContinuousClock.now
        let message: FileMessage
        switch await read() {
        case .message(let read?):
          message = read
        // The stream ended before done.
        case .message(nil):
          return cut()
        case .over(let arrival):
          return arrival
        }
        times.waiting += .now - waited
        let handing = ContinuousClock.now
        // Credit counts what came on the lane, once, so what a block holds costs nothing more.
        let cost = SideCredit.cost(of: message)
        guard credit.add(cost) else {
          return await fail(.badEntry)
        }
        if let arrival = await outOfTurn(message) {
          return arrival
        }
        let failure: FileFailure?
        switch await take(message) {
        case .written(let wrong):
          failure = wrong
        case .over(let arrival):
          return arrival
        }
        times.handing += .now - handing
        if let failure {
          return await fail(failure)
        }
        if let more = credit.wrote(cost) {
          times.credits += 1
          do {
            try await stream.send(.credit(more))
          } catch {
            return cut()
          }
        }
      }
    }

    // Asks the stream for its next message and waits for it, or for the person's cancel.
    private mutating func read() async -> Read {
      ask.yield()
      asking = true
      let answer = await heard.next(isolation: #isolation)
      if case .read = answer {
        asking = false
      }
      switch answer {
      case .read(.success(let read)):
        return .message(read)
      case .read(.failure(.garbled)):
        return .over(await fail(.badEntry))
      case .cancelled:
        let failed = await fail(.cancelled)
        try? await stream.finish()
        return .over(failed)
      // The stream closed, or the session ended under the transfer; overdue is heard only once the receiver decided.
      case .read(.failure), .overdue, nil:
        return .over(cut())
      }
    }

    // How the transfer ends when `message` may not come now, or nil when it may: until the sender says where it goes
    // on from, only that, its refusal or a failure may come; while a block is arriving, nothing but its slices or a
    // failure.
    private func outOfTurn(_ message: FileMessage) async -> FileArrival? {
      if let resumed {
        switch message {
        case .from, .failed:
          return nil
        case .refuse(let refusal) where !resumed.sharedMacReceives && resumed.allows(refusal):
          return .refused(refusal)
        default:
          return await fail(.badEntry)
        }
      }
      guard block != nil else {
        return nil
      }
      switch message {
      case .packed, .failed:
        return nil
      default:
        return await fail(.badEntry)
      }
    }

    private mutating func take(_ message: FileMessage) async -> Step {
      switch message {
      case .entry(let entry):
        return .written(take(entry))
      case .data(let data):
        return .written(take(data))
      case .block(let header):
        block = FileUnpacking(header)
        return .written(nil)
      case .done:
        return .over(await land())
      case .packed(let packed):
        return .written(take(packed))
      case .from(let from) where resumed != nil:
        return .written(take(from))
      case .failed(let failure):
        return .over(.failed(failure))
      case .offer, .fetch, .accept, .refuse, .landed, .credit, .resume, .held, .from:
        return .over(await fail(.badEntry))
      }
    }

    // Waits for the read a cancel overtook to come back, or for the wait for it to run out.
    mutating func answered() async {
      while case .cancelled = await heard.next(isolation: #isolation) {
        continue
      }
    }

    // The sender goes on from the place held, or from the start of its item: what was written of that item is cut back
    // to there, and the file opened again to go on.
    private mutating func take(_ from: FileFrom) -> FileFailure? {
      resumed = nil
      if let failure = kept.resume(from: from.offset) {
        return failure
      }
      guard let open = kept.intake.open else {
        return nil
      }
      writing = kept.store.reopen(open.path, from.offset)
      return writing == nil ? .couldntWrite : nil
    }

    private mutating func take(_ entry: FileEntry) -> FileFailure? {
      let again = kept.intake.reopened
      if let failure = kept.intake.take(entry) {
        return failure
      }
      guard !again else {
        return nil
      }
      let path = entry.path.parts
      switch entry.item {
      case .folder:
        guard kept.store.folder(path) else {
          return .couldntWrite
        }
        kept.folders.append((path, entry.changed))
      case .file(let size, _):
        guard let file = kept.store.file(path) else {
          return .couldntWrite
        }
        writing = file
        if size == 0 {
          return close(path, entry.item, entry.changed)
        }
      case .link:
        break
      }
      return nil
    }

    private mutating func take(_ data: FileData) -> FileFailure? {
      take(bytes: data.bytes)
    }

    // The open file's next bytes: one data message's, or a run of them from a block.
    private mutating func take(bytes: Data) -> FileFailure? {
      guard let open = kept.intake.open else {
        return .badEntry
      }
      if let failure = kept.intake.take(data: bytes.count) {
        return failure
      }
      guard writing?.write(bytes) == true else {
        return .couldntWrite
      }
      kept.written += UInt64(bytes.count)
      progress(kept.written)
      guard kept.intake.open == nil else {
        return nil
      }
      return close(open.path, .file(size: 0, runs: open.runs), open.changed)
    }

    // A slice of the block arriving; once it is whole, its entries and data in order, as if they had come in its place.
    private mutating func take(_ packed: FilePacked) -> FileFailure? {
      // Kept in place: a copy taken out first would share the bytes so far, and each slice would copy them all again.
      guard block?.take(packed.bytes) == true, let unpacking = block else {
        return .badEntry
      }
      guard unpacking.isWhole else {
        return nil
      }
      block = nil
      let unpacked = ContinuousClock.now
      let messages = unpacking.messages()
      times.unpacking += .now - unpacked
      // A run of data is written at once: a block of tiny data messages would otherwise be a write for each.
      guard let messages, let parts = FileStep.parts(of: messages) else {
        return .badEntry
      }
      for part in parts {
        let failure: FileFailure? =
          switch part {
          case .entry(let entry): take(entry)
          case .bytes(let bytes): take(bytes: bytes)
          }
        if let failure {
          return failure
        }
      }
      return nil
    }

    private mutating func close(_ path: [String], _ item: FileItem, _ changed: UInt64) -> FileFailure? {
      let closed = writing?.close() ?? false
      writing = nil
      guard closed, kept.store.settle(path, item, changed) else {
        return .couldntWrite
      }
      return nil
    }

    // Done: every link now, and each folder as it came, the deepest first, as writing in it changes its date.
    private mutating func land() async -> FileArrival {
      // A block left open was cut short: done is refused while one is, as anything else is.
      guard block == nil else {
        return await fail(.badEntry)
      }
      if let failure = kept.intake.done() {
        return await fail(failure)
      }
      for link in kept.intake.links where !kept.store.link(link.path, link.target) {
        return await fail(.couldntWrite)
      }
      for folder in kept.folders.reversed() where !kept.store.settle(folder.path, .folder, folder.changed) {
        return await fail(.couldntWrite)
      }
      return .arrived(kept.intake.roots)
    }

    // The stream ended before done: what was written stays, the file open closed and a block half there dropped.
    private mutating func cut() -> FileArrival {
      _ = writing?.close()
      writing = nil
      block = nil
      return .cut(kept)
    }

    private func fail(_ failure: FileFailure) async -> FileArrival {
      _ = writing?.close()
      try? await stream.send(.failed(failure))
      return .failed(failure)
    }
  }
}
