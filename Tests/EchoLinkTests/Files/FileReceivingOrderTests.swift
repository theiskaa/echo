import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

// Which message a receiver takes in each place a transfer stands: receiving, waiting to hear where a resumed transfer
// goes on from, and inside a packed block. Each is followed by the end of the stream, so a message taken leaves the
// transfer cut, and one that may not come fails it or, as a resume allows, is a refusal.
struct FileReceivingOrderTests {
  private static func path(_ parts: String...) throws -> WirePath {
    try #require(WirePath(parts))
  }

  // One of each message, by name.
  private static func messages() throws -> [(String, FileMessage)] {
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
    let entry = try #require(FileEntry(path: try path("a"), changed: 0, item: .file(size: 9, runs: false)))
    let packed = try #require(FilePacking.pack(Data.logLines(20_000), with: .lzfse, room: 20_000))
    let block = try #require(FileBlock(method: .lzfse, unpacked: 20_000, packed: packed.count))
    let digest = try #require(FilePrefix.digest(of: .bytes(Data()), count: 0))
    return [
      ("offer", .offer(offer)),
      ("fetch", .fetch(try #require(FileFetch(id: 1)))),
      ("accept", .accept),
      ("refuse gone", .refuse(.gone)),
      ("refuse no room", .refuse(.noRoom)),
      ("refuse too many", .refuse(.tooManyItems)),
      ("entry", .entry(entry)),
      ("data", .data(try #require(FileData(Data("1234".utf8))))),
      ("block", .block(block)),
      ("packed", .packed(try #require(FilePacked(packed.prefix(10))))),
      ("done", .done),
      ("landed", .landed(FileLanding(outcome: .saved, name: "a"))),
      ("failed", .failed(.couldntWrite)),
      ("credit", .credit(try #require(FileCredit(bytes: 1)))),
      ("resume", .resume(try #require(FileResume(offer: offer)))),
      ("held", .held(FileHeld(item: 0, offset: 0, digest: digest))),
      ("from", .from(FileFrom(offset: 0))),
    ]
  }

  // A store of its own in memory.
  private static func store() -> FileStore {
    let tree = FileTree()
    return tree.store(at: "/in")
  }

  // A stream that gives these messages and then ends, telling `told` what the receiver sends.
  private static func stream(_ messages: [FileMessage], told: Recorder<FileMessage>) -> SideStream<FileMessage> {
    let waiting = Mutex(messages.map { $0.encoded() })
    return SideStream<FileMessage>(
      send: { bytes in
        let kind = bytes[bytes.startIndex + Framing.headerSize - 1]
        if let message = try? FileMessage.decode(kind: kind, body: bytes.dropFirst(Framing.headerSize)) {
          told.record(message)
        }
      },
      receive: { _ in
        guard let next = waiting.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          return nil
        }
        return (next[next.startIndex + Framing.headerSize - 1], next.dropFirst(Framing.headerSize))
      },
      finish: {},
      end: {}
    )
  }

  // How a transfer ended, and what the receiver told the sender last but a credit, in a word or two.
  private static func said(_ arrival: FileArrival, _ told: Recorder<FileMessage>) -> String {
    let last = told.all.last { if case .credit = $0 { false } else { true } }
    let tail =
      switch last {
      case .failed(let failure)?: ", told \(failure)"
      case .held?, nil: ""
      case let other?: ", told \(other)"
      }
    return
      switch arrival
    {
    case .arrived(let roots): "arrived \(roots)" + tail
    case .cut: "cut" + tail
    case .failed(let failure): "failed \(failure)" + tail
    case .refused(let refusal): "refused \(refusal)" + tail
    }
  }

  // What a transfer cut after four of a nine byte file's bytes was kept as, offered for `purpose`.
  private static func kept(_ purpose: FilePurpose) async throws -> PartialArrival {
    let offer = try #require(FileOffer(purpose: purpose, items: 1, bytes: 9, name: "a"))
    let entry = try #require(FileEntry(path: try path("a"), changed: 0, item: .file(size: 9, runs: false)))
    let data = FileMessage.data(try #require(FileData(Data("1234".utf8))))
    let arrival = await FileReceiving.receive(
      offer,
      on: stream([.entry(entry), data], told: Recorder()),
      into: Self.store()
    )
    guard case .cut(let partial) = arrival else {
      Issue.record("not cut: \(arrival)")
      throw CancellationError()
    }
    return partial
  }

  @Test("a receiver takes only what may come where the transfer stands, every message in every place")
  func table() async throws {
    let messages = try Self.messages()
    let block = try #require(messages.first { $0.0 == "block" }?.1)
    var seen: [String: [String]] = [:]
    for (name, message) in messages {
      let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
      let told = Recorder<FileMessage>()
      let fresh = await FileReceiving.receive(
        offer,
        on: Self.stream([message], told: told),
        into: Self.store()
      )
      let inBlockTold = Recorder<FileMessage>()
      let inBlock = await FileReceiving.receive(
        offer,
        on: Self.stream([block, message], told: inBlockTold),
        into: Self.store()
      )
      let dropTold = Recorder<FileMessage>()
      let drop = await FileReceiving.resume(try await Self.kept(.dropped), on: Self.stream([message], told: dropTold))
      let copyTold = Recorder<FileMessage>()
      let copy = await FileReceiving.resume(
        try await Self.kept(.pastedFiles),
        on: Self.stream([message], told: copyTold)
      )
      seen[name] = [
        Self.said(fresh, told), Self.said(inBlock, inBlockTold), Self.said(drop, dropTold),
        Self.said(copy, copyTold),
      ]
    }
    // Receiving, inside a block, resuming a drop, resuming a copy.
    let bad = "failed badEntry, told badEntry"
    let expected: [String: [String]] = [
      "offer": [bad, bad, bad, bad],
      "fetch": [bad, bad, bad, bad],
      "accept": [bad, bad, bad, bad],
      "refuse gone": [bad, bad, bad, "refused gone"],
      "refuse no room": [bad, bad, bad, bad],
      "refuse too many": [bad, bad, bad, bad],
      "entry": ["cut", bad, bad, bad],
      "data": [bad, bad, bad, bad],
      "block": ["cut", bad, bad, bad],
      "packed": [bad, "cut", bad, bad],
      "done": [bad, bad, bad, bad],
      "landed": [bad, bad, bad, bad],
      "failed": ["failed couldntWrite", "failed couldntWrite", "failed couldntWrite", "failed couldntWrite"],
      "credit": [bad, bad, bad, bad],
      "resume": [bad, bad, bad, bad],
      "held": [bad, bad, bad, bad],
      "from": [bad, bad, "cut", "cut"],
    ]
    for (name, _) in messages {
      #expect(seen[name] == expected[name], "\(name)")
    }
  }

  @Test("a resumed transfer hears where it goes on from once, at the place held or its item's start, and nowhere else")
  func from() async throws {
    let from: (UInt64) -> FileMessage = { .from(FileFrom(offset: $0)) }
    let entry = FileMessage.entry(
      try #require(FileEntry(path: try Self.path("a"), changed: 0, item: .file(size: 9, runs: false)))
    )
    let cases: [([FileMessage], String)] = [
      ([from(4)], "cut"),
      ([from(0)], "cut"),
      ([from(2)], "failed badEntry, told badEntry"),
      ([from(0), from(0)], "failed badEntry, told badEntry"),
      ([from(4), entry], "cut"),
      ([from(4), entry, .data(try #require(FileData(Data("56789".utf8)))), .done], "arrived [\"a\"]"),
    ]
    for (messages, expected) in cases {
      let told = Recorder<FileMessage>()
      let arrival = await FileReceiving.resume(try await Self.kept(.dropped), on: Self.stream(messages, told: told))
      #expect(Self.said(arrival, told) == expected, "\(messages)")
    }
  }
}
