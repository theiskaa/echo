import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

// Files and pictures copied on the shared Mac, offered as the viewer lets go and fetched by it, against a session.
extension OffersTests {
  @Test("a fetch leaving goes while a drop arriving waits, and the drop then lands")
  func bothWays() async throws {
    let landing = FakeLanding()
    try await session(copies: [Self.report], landing: landing.landing) { viewer in
      let offered = try await Self.offered(viewer)
      // A drop accepted and then held, its file half sent.
      let drop = try await viewer.openFileStream()
      try await drop.send(.offer(try #require(FileOffer(purpose: .dropped, items: 1, bytes: 8, name: "a"))))
      #expect(try await drop.next() == .accept)
      let path = try #require(WirePath(["a"]))
      let entry = try #require(FileEntry(path: path, changed: 0, item: .file(size: 8, runs: false)))
      try await drop.send(.entry(entry))
      guard case .received = try await Self.fetch(offered.id, on: viewer) else {
        Issue.record("the fetch waited for the drop")
        return
      }
      try await drop.send(.data(try #require(FileData(Data("12345678".utf8)))))
      try await drop.send(.done)
      #expect(try await drop.next() == .landed(FileLanding(outcome: .shown, name: "a")))
      await drop.end()
    }
  }

  @Test("a viewer that fetches and never reads leaves the session answering")
  func neverReads() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = Self.copyingBig()
    async let session: Void = Self.serve(host, hands: hands, files: Self.big.source)
    try await Self.answered(on: viewer)
    let (stream, _) = try await Self.fetchAccepted(on: viewer)
    #expect(try await Self.answered(on: viewer))
    close()
    _ = await session
    await stream.end()
  }

  @Test("while a fetch goes this Mac probes at every tick, as the fetch's pace reads them, even to a viewer that rests")
  func probesWhileSending() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = Self.copyingBig()
    let clock = ManualClock()
    async let session: Void = Self.serve(
      host,
      hands: hands,
      pause: { try await clock.sleep(for: $0) },
      files: Self.big.source
    )
    try await viewer.control.send(.beat(try #require(Beat(every: 1_000))))
    try await Self.answered(on: viewer)
    let (stream, _) = try await Self.fetchAccepted(on: viewer)
    // The first of the copy's bytes came, so it is being sent; it stops there, as the viewer gives no more credit.
    _ = try await stream.next()
    // A tick of the probes' clock at a time, what this Mac probed with read up to its answer to the viewer's.
    var probes: [UInt32] = []
    for id in UInt32(1)...50 where probes.count < 6 {
      await clock.until(asleep: ProbeBeat.interval)
      clock.advance(by: ProbeBeat.interval)
      try await viewer.control.send(.clockProbe(ClockProbe(id: id, sent: 42)))
      while true {
        let message = try await viewer.control.receive()
        if case .clockProbe(let probe) = message {
          probes.append(probe.id)
        } else if case .clockReply(let reply) = message, reply.id == id {
          break
        }
      }
    }
    #expect(probes == Array(1...6))
    close()
    _ = await session
    await stream.end()
  }

  @Test("a fetch the link cut goes on from where it stopped on the viewer's next session, and lands once, whole")
  func cutThenResumed() async throws {
    // The session ends as a lost link noticed on the control lane first ends it.
    try await resumed { viewer, _ in try await viewer.control.send(.notice(.ended)) }
  }

  @Test("a fetch under way as a standby takes the session over goes on from where it stopped on the next session")
  func handedOverThenResumed() async throws {
    try await resumed { _, end in end.yield(.handOver) }
  }

  @Test("a fetch the link cut goes on while the session before still lets go of what it held, as input waits")
  func resumedWhileLettingGo() async throws {
    let before = Ending()
    defer { before.finish() }
    let ending: @Sendable (Link, AsyncStream<Closing>.Continuation) async throws -> Void = { viewer, _ in
      try await viewer.control.send(.notice(.ended))
    }
    try await resumed(after: { await before.wait() }, ending: ending)
  }

  // A fetch the first session sends until the viewer took part of it and the sender waits out its pace, when `ending`
  // ends that session under it; the next session, waiting on `after` before it posts, takes it up where it stands.
  private func resumed(
    after: (@Sendable () async -> Void)? = nil,
    ending: (Link, AsyncStream<Closing>.Continuation) async throws -> Void
  ) async throws {
    let big = Data.noise(1_000_000)
    let files = FileTree(["/c": .folder, "/c/big": .file(big, runs: false)])
    let fetches = HeldTransfers<Offered>(pause: ManualClock.never)
    let target = FileTree()
    let hands = FakeHands()
    hands.copies.withLock { $0 = [.files([URL(filePath: "/c/big")])] }
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    let (passed, pacing) = (Ending(), ManualClock())
    async let first: Void = Self.serve(
      host,
      hands: hands,
      fetches: fetches,
      files: files.source,
      ended: ended,
      paceWait: { _ in
        if passed.hasEnded {
          try await pacing.sleep(for: .seconds(1))
        }
      }
    )
    _ = try await Self.answered(on: viewer)
    let offered = try await Self.offered(viewer)
    let stream = try await viewer.openFileStream()
    try await stream.send(.fetch(try #require(FileFetch(id: offered.id))))
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("nothing was offered on the stream")
      return
    }
    try await stream.send(.accept)
    let marked = Self.marking(target.store(at: "/in"), past: 300_000) { passed.finish() }
    async let received = FileReceiving.receive(offer, on: stream, into: marked)
    await pacing.until(asleep: .seconds(1))
    try await ending(viewer, end)
    _ = await first
    close()
    guard case .cut(let partial) = await received else {
      Issue.record("the fetch wasn't cut")
      return
    }
    await stream.end()
    let (next, nextHost, closeNext) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    async let second: Void = Self.serve(nextHost, hands: hands, fetches: fetches, files: files.source, after: after)
    _ = try await Self.answered(on: next)
    let resuming = try await next.openFileStream()
    try await resuming.send(.resume(try #require(FileResume(offer: offer))))
    let arrival = await FileReceiving.resume(partial, on: resuming)
    #expect(arrival == .arrived(["big"]))
    #expect(target.node("/in/big") == .file(big, runs: false))
    #expect(target.events.contains("reopen /in/big at \(partial.held.offset)") && partial.held.offset > 0)
    try await resuming.send(.landed(FileLanding(outcome: .onClipboard, name: "big")))
    try? await resuming.finish()
    await resuming.end()
    closeNext()
    _ = await second
  }

  // A store that calls `passed` once more than `bytes` were written through it, and writes on.
  private static func marking(
    _ store: FileStore,
    past bytes: Int,
    passed: @escaping @Sendable () -> Void
  ) -> FileStore {
    var marking = store
    let file = store.file
    let written = Mutex(0)
    marking.file = { path in
      file(path)
        .map { opened in
          FileWrite(
            write: { chunk in
              if written.withLock({ count in
                count += chunk.count
                return count > bytes
              }) {
                passed()
              }
              return opened.write(chunk)
            },
            close: opened.close
          )
        }
    }
    return marking
  }
}
