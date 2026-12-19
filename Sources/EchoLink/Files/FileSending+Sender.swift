import EchoWire
import Foundation

extension FileSending {
  /// One transfer's sender: each step the maker hands it, within the receiver's credit and at the side pace.
  struct Sender {
    let stream: SideStream<FileMessage>
    var heard: AsyncStream<Heard>.Iterator
    let watch: QuietWatch
    // How long the receiver may say nothing once every byte is sent, as it places them.
    let placing: Duration
    let pace: Pace
    let progress: @Sendable (UInt64) -> Void
    let unreadable: @Sendable (String) -> Void
    var credit = SideCredit()
    var schedule = PaceSchedule()
    var handed: UInt64 = 0
    var times: FileTimes

    init(
      stream: SideStream<FileMessage>,
      heard: AsyncStream<Heard>.Iterator,
      watch: QuietWatch,
      placing: Duration,
      pace: Pace,
      progress: @escaping @Sendable (UInt64) -> Void,
      unreadable: @escaping @Sendable (String) -> Void
    ) {
      self.stream = stream
      self.heard = heard
      self.watch = watch
      self.placing = placing
      self.pace = pace
      times = FileTimes(now: pace.now)
      self.progress = progress
      self.unreadable = unreadable
    }

    mutating func send(_ taker: FileAhead.Taker) async -> FileEnd {
      var steps = taker
      while true {
        let waited = pace.now()
        guard let step = await steps.next() else {
          break
        }
        times.making += pace.now() - waited
        // A cancel while the sender waited for the step acts as it comes.
        if pace.cancelled() {
          return await fail(.cancelled, on: stream)
        }
        if let end = await send(step) {
          return end
        }
      }
      // The steps end early only when the session ended under the transfer.
      guard !Task.isCancelled else {
        return .cut
      }
      do {
        try await stream.send(.done)
        try await stream.finish()
      } catch {
        // A sender the session's end cancels is told its send failed while the send goes on (``ShieldedSend``): done
        // may have gone, and the files been placed.
        return .unanswered
      }
      return await last()
    }

    // Sends one step: entries, file bytes cut at the pace, or a block's header then its bytes cut the same way; an end
    // when the transfer ended instead.
    private mutating func send(_ step: FileStep) async -> FileEnd? {
      switch step {
      case .from(let from, let handed):
        return await put(.from(from), handing: handed)
      case .plain(let parts, _):
        for part in parts {
          switch part {
          case .entry(let entry):
            if let end = await put(.entry(entry)) {
              return end
            }
          case .bytes(let bytes):
            let before = handed
            if let end = await cut(bytes, packed: false, handing: { before + UInt64($0) }) {
              return end
            }
          }
        }
        return nil
      case .packed(let block, let bytes, let files):
        if let end = await put(.block(block)) {
          return end
        }
        // Progress through a block is in proportion to its packed bytes, and lands on its files' bytes at its end.
        let before = handed
        let handing: (Int) -> UInt64 = { before + UInt64(files) * UInt64($0) / UInt64(block.packed) }
        return await cut(bytes, packed: true, handing: handing)
      case .unreadable(let root):
        if let root {
          unreadable(root)
        }
        return await fail(.couldntRead, on: stream)
      }
    }

    // Sends bytes in pieces the pace sizes, as data or packed slices, saying the files' bytes handed after the bytes
    // so far.
    private mutating func cut(_ bytes: Data, packed: Bool, handing: (Int) -> UInt64) async -> FileEnd? {
      var at = bytes.startIndex
      while at < bytes.endIndex {
        let end = min(at + min(max(pace.piece(), 1), FileData.longest), bytes.endIndex)
        guard let message = Self.piece(bytes[at..<end], packed: packed) else {
          return await fail(.couldntRead, on: stream)
        }
        at = end
        if let ended = await put(message, handing: handing(at - bytes.startIndex)) {
          return ended
        }
      }
      return nil
    }

    // Sends one entry or piece within the credit and what the pace lets sit unread, waiting for more credit when it is
    // spent, and keeps the pace; an end when the transfer ended instead. A piece says the files' bytes handed so far. A
    // receiver that gives no credit for the quiet limit cuts the transfer, to be taken up as one the link cut.
    private mutating func put(_ message: FileMessage, handing total: UInt64? = nil) async -> FileEnd? {
      let cost = SideCredit.cost(of: message)
      let waited = pace.now()
      var waiting = false
      defer { watch.end() }
      while !credit.allows(cost, within: pace.unread()) {
        if !waiting {
          watch.begin()
          waiting = true
        }
        switch await heard.next(isolation: #isolation) {
        case .reply(.message(.credit(let more))) where credit.given(more):
          times.given(Int(more.bytes))
          continue
        case .reply(.message(.failed(let failure))):
          return .failed(failure)
        case .cancelled:
          return await fail(.cancelled, on: stream)
        case .quiet(let count) where watch.isQuiet(count):
          return .cut
        case .quiet:
          continue
        case .reply(.ended), .reply(.unreadable), nil:
          return Reply.gone(taken: true)
        case .reply(.message):
          return await fail(.badEntry, on: stream)
        }
      }
      watch.end()
      times.waiting += pace.now() - waited
      let handing = pace.now()
      do {
        try await stream.send(message)
      } catch {
        return .cut
      }
      times.handing += pace.now() - handing
      times.left(cost)
      // Counted as it leaves, so a piece the person cancels in the wait after it still counts.
      handed = total ?? handed
      progress(handed)
      _ = credit.add(cost)
      let now = pace.now()
      guard let wait = schedule.sent(at: now, gap: .nanoseconds(Int64(clamping: pace.sent(cost)))) else {
        // Behind schedule nothing waits, so a cancel is asked for here.
        return pace.cancelled() ? await fail(.cancelled, on: stream) : nil
      }
      do {
        try await pace.wait(UInt64(wait / .nanoseconds(1)))
      } catch {
        // The wait throws for the person's cancel, or as the session ending cancels this task, which cuts the transfer.
        return pace.cancelled() ? await fail(.cancelled, on: stream) : .cut
      }
      times.pacing += pace.now() - now
      return nil
    }

    private static func piece(_ bytes: Data, packed: Bool) -> FileMessage? {
      if packed {
        guard let slice = FilePacked(bytes) else {
          return nil
        }
        return .packed(slice)
      }
      guard let data = FileData(bytes) else {
        return nil
      }
      return .data(data)
    }

    // After done: the receiver's word, past any credit still on its way. A cancel now comes too late to change it; a
    // receiver that says nothing for the quiet limit, or whose direction ends first, leaves it unanswered, to be taken
    // up as one the link cut.
    private mutating func last() async -> FileEnd {
      watch.begin(lasting: placing)
      defer { watch.end() }
      while let heard = await heard.next(isolation: #isolation) {
        switch heard {
        case .reply(.message(.landed(let landing))):
          return .landed(landing)
        case .reply(.message(.failed(let failure))):
          return .failed(failure)
        case .quiet(let count) where watch.isQuiet(count):
          return .unanswered
        case .reply(.message(.credit)), .cancelled, .quiet:
          continue
        case .reply(.message):
          return .failed(.badEntry)
        case .reply(.ended), .reply(.unreadable):
          return .unanswered
        }
      }
      return .unanswered
    }
  }
}
