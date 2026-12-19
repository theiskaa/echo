import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

// How a receiver's transfer ends, and what each end leaves: what the sender was told, whether this end finished its
// direction, how often the file open was closed, and what the store did.
@Suite(.timeLimit(.minutes(1)))
struct FileReceivingEndingTests {
  // What one ending left.
  struct Left: Equatable, CustomTestStringConvertible {
    var arrival: String
    var told: [FileMessage]
    var finished: Bool
    var closes: Int
    var events: [String]

    var testDescription: String {
      "\(arrival), told \(told), finished \(finished), closes \(closes), \(events)"
    }
  }

  private static func path(_ parts: String...) throws -> WirePath {
    try #require(WirePath(parts))
  }

  private static func entry(_ size: Int) throws -> FileMessage {
    .entry(try #require(FileEntry(path: try path("a"), changed: 0, item: .file(size: UInt64(size), runs: false))))
  }

  private static func data(_ text: String) throws -> FileMessage {
    .data(try #require(FileData(Data(text.utf8))))
  }

  private static func said(_ arrival: FileArrival) -> String {
    switch arrival {
    case .arrived(let roots): "arrived \(roots)"
    case .cut(let partial): "cut at \(partial.held.item) \(partial.held.offset)"
    case .failed(let failure): "failed \(failure)"
    case .refused(let refusal): "refused \(refusal)"
    }
  }

  // Receives these messages, then, if `cancels`, holds the next read until the person cancels and the time given the
  // sender runs out; else the stream ends. `settles` says whether the store settles what it is asked to.
  private static func receive(
    _ messages: [FileMessage],
    cancels: Bool = false,
    settles: Bool = true,
    resuming: FilePurpose? = nil
  ) async throws -> Left {
    let tree = FileTree()
    let closes = Mutex(0)
    var store = tree.store(at: "/in")
    let (file, reopen, settle) = (store.file, store.reopen, store.settle)
    let counted: @Sendable (FileWrite) -> FileWrite = { opened in
      FileWrite(
        write: opened.write,
        close: {
          closes.withLock { $0 += 1 }
          return opened.close()
        }
      )
    }
    store.file = { path in
      file(path)
        .map(counted)
    }
    store.reopen = { path, length in
      reopen(path, length)
        .map(counted)
    }
    store.settle = { path, item, changed in settles && settle(path, item, changed) }
    let waiting = Mutex(messages.map { $0.encoded() })
    let told = Recorder<FileMessage>()
    let finished = Mutex(false)
    let (reading, read) = AsyncStream<Void>.makeStream()
    let stream = SideStream<FileMessage>(
      send: { bytes in
        let kind = bytes[bytes.startIndex + Framing.headerSize - 1]
        if let message = try? FileMessage.decode(kind: kind, body: bytes.dropFirst(Framing.headerSize)) {
          told.record(message)
        }
      },
      receive: { (_: Int) async throws(LinkError) -> (kind: UInt8, body: Data)? in
        if let next = waiting.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) {
          return (next[next.startIndex + Framing.headerSize - 1], next.dropFirst(Framing.headerSize))
        }
        guard cancels else {
          return nil
        }
        read.yield()
        try? await ManualClock.never(.seconds(1))
        throw .closed
      },
      finish: { finished.withLock { $0 = true } },
      end: {}
    )
    let cancel = Recorder<@Sendable () -> Void>()
    let arrival: FileArrival
    if let resuming {
      let offer = try #require(FileOffer(purpose: resuming, items: 1, bytes: 9, name: "a"))
      var kept = PartialArrival(offer, store: store)
      _ = kept.intake.take(try #require(FileEntry(path: try path("a"), changed: 0, item: .file(size: 9, runs: false))))
      arrival = await FileReceiving.resume(kept, on: stream)
    } else {
      let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
      async let received = FileReceiving.receive(
        offer,
        on: stream,
        into: store,
        cancelling: cancel.record,
        lingering: {}
      )
      if cancels {
        var reads = reading.makeAsyncIterator()
        await reads.next()
        let person = try #require(cancel.last)
        person()
      }
      arrival = await received
    }
    return Left(
      arrival: said(arrival),
      told: told.all,
      finished: finished.withLock { $0 },
      closes: closes.withLock { $0 },
      events: tree.events
    )
  }

  @Test("a transfer done whole arrives, tells nothing, closes its file once and keeps what came")
  func whole() async throws {
    let left = try await Self.receive([try Self.entry(9), try Self.data("123456789"), .done])
    let events = ["file /in/a", "settle /in/a"]
    #expect(left == Left(arrival: "arrived [\"a\"]", told: [], finished: false, closes: 1, events: events))
  }

  @Test("a stream that ends before done is cut, keeps what was written and closes the file open")
  func connectionLost() async throws {
    let left = try await Self.receive([try Self.entry(9), try Self.data("1234")])
    #expect(left == Left(arrival: "cut at 0 4", told: [], finished: false, closes: 1, events: ["file /in/a"]))
  }

  @Test("the sender's failure ends it unsaid, leaves the file open unclosed and throws away what came")
  func failedThere() async throws {
    let left = try await Self.receive([try Self.entry(9), try Self.data("1234"), .failed(.couldntRead)])
    #expect(
      left
        == Left(
          arrival: "failed couldntRead",
          told: [],
          finished: false,
          closes: 0,
          events: ["file /in/a", "discard /in"]
        )
    )
  }

  @Test("a failure here tells the sender, closes the file open and throws away what came")
  func failedHere() async throws {
    let left = try await Self.receive([try Self.entry(9), try Self.data("1234567890")])
    #expect(
      left
        == Left(
          arrival: "failed badEntry",
          told: [.failed(.badEntry)],
          finished: false,
          closes: 1,
          events: ["file /in/a", "discard /in"]
        )
    )
  }

  @Test("a file the store can't settle fails as unwritten, told to the sender, and nothing is kept")
  func unsettled() async throws {
    let left = try await Self.receive([try Self.entry(9), try Self.data("123456789"), .done], settles: false)
    #expect(
      left
        == Left(
          arrival: "failed couldntWrite",
          told: [.failed(.couldntWrite)],
          finished: false,
          closes: 1,
          events: ["file /in/a", "discard /in"]
        )
    )
  }

  @Test("a cancel inside a block tells the sender, ends this direction, and nothing of the block is kept")
  func cancelledInBlock() async throws {
    let packed = try #require(FilePacking.pack(Data.logLines(20_000), with: .lzfse, room: 20_000))
    let block = FileMessage.block(try #require(FileBlock(method: .lzfse, unpacked: 20_000, packed: packed.count)))
    let slice = FileMessage.packed(try #require(FilePacked(packed.prefix(10))))
    let left = try await Self.receive([block, slice], cancels: true)
    #expect(
      left
        == Left(
          arrival: "failed cancelled",
          told: [.failed(.cancelled)],
          finished: true,
          closes: 0,
          events: ["discard /in"]
        )
    )
  }

  @Test("a cancel while a file is open tells the sender, ends this direction, closes it and keeps nothing")
  func cancelledInFile() async throws {
    let left = try await Self.receive([try Self.entry(9), try Self.data("1234")], cancels: true)
    #expect(
      left
        == Left(
          arrival: "failed cancelled",
          told: [.failed(.cancelled)],
          finished: true,
          closes: 1,
          events: ["file /in/a", "discard /in"]
        )
    )
  }

  @Test("a copy taken up that the sender no longer has is refused unsaid and thrown away, read back first or not")
  func refused() async throws {
    let left = try await Self.receive([.refuse(.gone)], resuming: .pastedFiles)
    #expect(left.arrival == "refused gone")
    #expect(left.told.count <= 1)
    #expect(left.told.allSatisfy { if case .held = $0 { true } else { false } })
    #expect(left.finished == false)
    #expect(left.events == ["discard /in"])
  }
}
