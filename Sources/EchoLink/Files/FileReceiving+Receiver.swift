import EchoWire
import Foundation

extension FileReceiving {
  /// One transfer's receiver: each message the stream hands it, checked, written, and its credit given back.
  struct Receiver {
    // What a read came to: the stream's next message, nil at its end, or the transfer over.
    private enum Read {
      case message(FileMessage?)
      case over(Ending)
    }

    // What taking a message came to: written, with what went wrong if anything did, or the transfer over.
    private enum Step {
      case written(FileFailure?)
      case over(Ending)
    }

    let stream: SideStream<FileMessage>
    let ask: AsyncStream<Void>.Continuation
    var heard: AsyncStream<Heard>.Iterator
    let progress: @Sendable (UInt64) -> Void
    // The time on the transfer's clock, which its times are read on.
    let elapsed: @Sendable () -> Duration
    // Whether a read was asked for that hasn't come back.
    var asking = false
    // What was taken so far, and where it is written.
    var kept: PartialArrival
    // Which message may come next.
    var order: FileOrder
    var credit = SideCredit()
    var times: FileTimes
    var writing: FileWrite?
    // The block arriving, from its header until its last slice is taken.
    var block: FileUnpacking?

    init(
      _ kept: PartialArrival,
      resumed: FileResume?,
      stream: SideStream<FileMessage>,
      ask: AsyncStream<Void>.Continuation,
      heard: AsyncStream<Heard>.Iterator,
      progress: @escaping @Sendable (UInt64) -> Void,
      elapsed: @escaping @Sendable () -> Duration
    ) {
      self.kept = kept
      order = FileOrder(resumed: resumed)
      self.stream = stream
      self.ask = ask
      self.heard = heard
      self.progress = progress
      self.elapsed = elapsed
      times = FileTimes(now: elapsed)
    }

    /// Receives until the transfer ends, then does what its end says: closes the file open, tells the sender, and
    /// finishes this end's direction.
    ///
    /// - Returns: How it ended.
    mutating func run() async -> Ending {
      let ending = await receive()
      if ending.closesFile {
        _ = writing?.close()
        writing = nil
      }
      if let told = ending.told {
        try? await stream.send(told)
      }
      if ending.finishes {
        try? await stream.finish()
      }
      return ending
    }

    private mutating func receive() async -> Ending {
      while true {
        let waited = elapsed()
        let message: FileMessage
        switch await read() {
        case .message(let read):
          // A stream that ended before done waited for its end too.
          times.waiting += elapsed() - waited
          guard let read else {
            return .cut
          }
          message = read
        case .over(let ending):
          return ending
        }
        let handing = elapsed()
        // Credit counts what came on the lane, once, so what a block holds costs nothing more.
        let cost = SideCredit.cost(of: message)
        guard credit.add(cost) else {
          return .failed(.badEntry)
        }
        switch order.verdict(on: message) {
        case .takes:
          order.took(message)
        case .refused(let refusal):
          return .refused(refusal)
        case .outOfTurn:
          return .failed(.badEntry)
        }
        let failure: FileFailure?
        switch await take(message) {
        case .written(let wrong):
          failure = wrong
        case .over(let ending):
          return ending
        }
        times.handing += elapsed() - handing
        if let failure {
          return .failed(failure)
        }
        if let more = credit.wrote(cost) {
          times.credits += 1
          do {
            try await stream.send(.credit(more))
          } catch {
            return .cut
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
        return .over(.failed(.badEntry))
      case .cancelled:
        return .over(.cancelled)
      // The stream closed, or the session ended under the transfer; overdue is heard only once the receiver decided.
      case .read(.failure), .overdue, nil:
        return .over(.cut)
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
        return .over(land())
      case .packed(let packed):
        return .written(take(packed))
      case .from(let from):
        return .written(take(from))
      case .failed(let failure):
        return .over(.failedThere(failure))
      // Never taken: ``FileOrder`` says they may not come.
      case .offer, .fetch, .accept, .refuse, .landed, .credit, .resume, .held:
        return .over(.failed(.badEntry))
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
      order.blockWhole()
      let unpacked = elapsed()
      let messages = unpacking.messages()
      times.unpacking += elapsed() - unpacked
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
    private mutating func land() -> Ending {
      if let failure = kept.intake.done() {
        return .failed(failure)
      }
      for link in kept.intake.links where !kept.store.link(link.path, link.target) {
        return .failed(.couldntWrite)
      }
      for folder in kept.folders.reversed() where !kept.store.settle(folder.path, .folder, folder.changed) {
        return .failed(.couldntWrite)
      }
      return .landed(kept.intake.roots)
    }
  }
}
