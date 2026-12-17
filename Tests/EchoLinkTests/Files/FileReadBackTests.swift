import Darwin
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

// A taken up transfer reads back what it held before it says where it stands: that reading back gives way to the
// sender's word and to another transfer waiting, however long it would take.
struct FileReadBackTests {
  // What a first stream left of a file of nine bytes: four of them.
  private static func partial() async throws -> PartialArrival {
    let target = FileTree()
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 9, name: "a"))
    let place = try #require(WirePath(["a"]))
    let entry = try #require(FileEntry(path: place, changed: 0, item: .file(size: 9, runs: false)))
    let (first, cut, _) = SideStream<FileMessage>.memoryPair()
    try await first.send(.entry(entry))
    try await first.send(.data(try #require(FileData(Data("1234".utf8)))))
    try await first.finish()
    guard case .cut(let partial) = await FileReceiving.receive(offer, on: cut, into: target.store(at: "/in")) else {
      Issue.record("not cut")
      throw CancellationError()
    }
    return partial
  }

  // The partial, its file read back only once the reading back is given up, as a file too long to read back in time.
  private static func endless(_ partial: PartialArrival) -> PartialArrival {
    var store = partial.store
    let read = store.read
    store.read = { path in
      read(path)
        .map { opened in
          FileRead(
            read: { count in
              while !Task.isCancelled {
                sched_yield()
              }
              return opened.read(count)
            },
            close: opened.close
          )
        }
    }
    return partial.moved(to: store)
  }

  @Test(
    "a resume the sender cancels as it reads back ends cancelled, saying nothing of where it stood",
    .timeLimit(.minutes(1))
  )
  func cancelledWhileReadingBack() async throws {
    let partial = Self.endless(try await Self.partial())
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    try await viewer.send(.failed(.cancelled))
    try await viewer.finish()
    let arrival = await FileReceiving.resume(partial, on: host)
    await host.end()
    #expect(arrival == .failed(.cancelled))
    #expect(try await viewer.next() == nil)
  }

  @Test("a resume another transfer waits behind as it reads back stops, keeping all it held", .timeLimit(.minutes(1)))
  func supersededWhileReadingBack() async throws {
    let partial = Self.endless(try await Self.partial())
    let (_, host, _) = SideStream<FileMessage>.memoryPair()
    let arrival = await FileReceiving.resume(partial, on: host, until: {})
    guard case .cut(let kept) = arrival else {
      Issue.record("not kept: \(arrival)")
      return
    }
    #expect(kept.held == (0, 4))
  }
}
