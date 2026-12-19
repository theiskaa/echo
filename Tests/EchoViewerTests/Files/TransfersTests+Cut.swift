import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

extension TransfersTests {
  // Serves a.txt, cut once the shared Mac has written some of it, with b.txt waiting behind: what the shared Mac kept.
  // `meanwhile` runs once the shared Mac took a.txt, before any of it is written; `placed` says whether a.txt's place
  // is still shown; `sending`, when given, hands the transfers what goes in place of the two drops, a.txt first.
  func cutFirst(
    _ transfers: Transfers,
    finished: @escaping @Sendable (String) -> Void = { _ in },
    placed: @escaping @MainActor @Sendable () -> Bool = { true },
    meanwhile: () async -> Void = {},
    sending: ((Transfers) async -> Void)? = nil
  ) async throws -> PartialArrival {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as this returns, however it returns, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    if let sending {
      await sending(transfers)
    } else {
      var drop = FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2) { finished("a.txt") }
      drop.placed = placed
      transfers.add(drop)
      transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2) { finished("b.txt") })
    }
    let first = try #require(await streams.next())
    guard case .offer(let offer) = try await first.next() else {
      Issue.record("no offer came")
      throw CancellationError()
    }
    try await first.send(.accept)
    await meanwhile()
    var store = FileTree()
      .store(at: "/in")
    let file = store.file
    store.file = { path in
      file(path)
        .map { opened in
          FileWrite(
            write: { bytes in
              defer { close() }
              return opened.write(bytes)
            },
            close: opened.close
          )
        }
    }
    let arrival = await FileReceiving.receive(offer, on: first, into: store)
    guard case .cut(let partial) = arrival else {
      Issue.record("not cut: \(arrival)")
      throw CancellationError()
    }
    return partial
  }

  @Test("a drop the link cuts waits for the connection with those behind it, and they end only once the visit is over")
  func linkDrops() async throws {
    let reports = Told<TransferReport>()
    let finished = Recorder<String>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    _ = try await cutFirst(transfers) { finished.record($0) }
    #expect(Self.ended(reports).isEmpty && finished.all.isEmpty)
    guard case .paused = reports.last?.stage else {
      Issue.record("not waiting for the connection: \(String(describing: reports.last))")
      return
    }
    transfers.close()
    #expect(Self.ended(reports) == ["a.txt": .dropped, "b.txt": .dropped])
    #expect(finished.all.sorted() == ["a.txt", "b.txt"])
  }

  @Test("files pasted to be kept that the link cuts wait for the connection, and are taken up on the next session")
  func keptPasteResumes() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    transfers.otherMacKeeps(true)
    let partial = try await cutFirst(
      transfers,
      sending: { transfers in
        await Self.served(transfers)
        transfers.paste([URL(filePath: "/d/a.txt")], kept: true)
      }
    )
    #expect(partial.offer.purpose == .kept)
    guard case .paused = reports.last?.stage else {
      Issue.record("not waiting for the connection: \(String(describing: reports.last))")
      return
    }
    transfers.otherMacKeeps(true)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    let resuming = try #require(await streams.next())
    #expect(try await resuming.next() == .resume(FileResume(offer: partial.offer)))
  }

  @Test("files pasted to be kept that the session ends before the other Mac took them fail, as any paste does")
  func keptPasteNotTakenFails() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    transfers.otherMacKeeps(true)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    await Self.served(transfers)
    transfers.paste([URL(filePath: "/d/a.txt")], kept: true)
    let offered = try #require(await streams.next())
    guard case .offer = try await offered.next() else {
      Issue.record("no offer came")
      return
    }
    close()
    await serving.value
    #expect(Self.ended(reports) == ["a.txt": .dropped])
  }

  @Test("a paste waiting as its session ends fails, and the drop waiting for the connection shows again")
  func pasteFailsBehindACut() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    _ = try await cutFirst(
      transfers,
      meanwhile: {
        transfers.paste(picture: Data("png".utf8), named: "Picture.png")
        await reports.until { reports.last?.waiting == 2 }
      }
    )
    #expect(Self.ended(reports) == ["Picture.png": .dropped])
    #expect(reports.last?.name == "a.txt")
    #expect(reports.last?.waiting == 1)
    guard case .paused = reports.last?.stage else {
      Issue.record("the drop waiting for the connection doesn't show: \(String(describing: reports.last))")
      return
    }
    transfers.close()
  }

  @Test("a session ending while a drop waits at the pace keeps it to be taken up, not cancelled")
  func endedAtThePace() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let (waits, wait) = AsyncStream<Void>.makeStream()
    // Waits as the clock's sleep does: until the task is cancelled, which throws.
    let pause: @Sendable (Duration) async throws -> Void = { _ in
      wait.yield()
      try await ManualClock.never(.seconds(1))
    }
    let transfers = Transfers(source: Self.tree().source, pause: pause, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    do {
      // Cancelled and waited for as this block ends, however it ends, with the link still open.
      async let _: Void = transfers.serve(viewer)
      transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
      let stream = try #require(await streams.next())
      _ = try await stream.next()
      try await stream.send(.accept)
      for await _ in waits {
        break
      }
    }
    #expect(Self.ended(reports).isEmpty)
    guard case .paused = reports.last?.stage else {
      Issue.record("not waiting for the connection: \(String(describing: reports.last))")
      return
    }
    close()
  }

  @Test("a drop the session ended before the other Mac took it goes again from the start on the next")
  func notTakenAgain() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    do {
      // Cancelled and waited for as this block ends, however it ends, once the link is closed.
      async let _: Void = transfers.serve(viewer)
      defer { close() }
      transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2))
      let first = try #require(await streams.next())
      _ = try await first.next()
    }
    let (next, nextHost, closeNext) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var nextStreams = nextHost.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(next)
    defer { closeNext() }
    let again = try await Self.land(try #require(await nextStreams.next()))
    #expect(again?.name == "b.txt")
  }

  @Test("a drop the link cut goes on from where it stopped on the next session, and its bar never moves back")
  func resumedNext() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    let partial = try await cutFirst(transfers)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    let resuming = try #require(await streams.next())
    #expect(try await resuming.next() == .resume(FileResume(offer: partial.offer)))
    let arrival = await FileReceiving.resume(partial, on: resuming)
    #expect(arrival == .arrived(["a.txt"]))
    try await resuming.send(.landed(FileLanding(outcome: .saved, name: "a.txt")))
    try await resuming.finish()
    await resuming.end()
    _ = try await Self.land(try #require(await streams.next()))
    await reports.until { Self.ended(reports).count == 2 }
    let saved: (String) -> FileEnd = { .landed(FileLanding(outcome: .saved, name: $0)) }
    #expect(Self.ended(reports) == ["a.txt": saved("a.txt"), "b.txt": saved("b.txt")])
    let sent = reports.all
      .filter { $0.name == "a.txt" }
      .compactMap { report -> UInt64? in
        switch report.stage {
        case .sending(let sent, _), .paused(let sent, _): sent
        case .reading, .ended: nil
        }
      }
    #expect(sent == sent.sorted())
  }

  @Test("a drop the other Mac no longer holds goes again from the start")
  func notHeld() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    _ = try await cutFirst(transfers)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    let resuming = try #require(await streams.next())
    _ = try await resuming.next()
    try await resuming.send(.refuse(.gone))
    try await resuming.finish()
    await resuming.end()
    let again = try await Self.land(try #require(await streams.next()))
    #expect(again?.name == "a.txt")
  }

  @Test("a drop whose taking up meets no answer twice on a live session ends unconfirmed, and the one behind it goes")
  func silentResumesEnd() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(
      source: Self.tree().source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { reports.record($0) }
    )
    _ = try await cutFirst(transfers)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    // Each time the shared Mac, still placing it, ends the resume without a word.
    for _ in 0..<2 {
      let resuming = try #require(await streams.next())
      guard case .resume = try await resuming.next() else {
        Issue.record("no resume came")
        return
      }
      try await resuming.finish()
      await resuming.end()
    }
    let next = try await Self.land(try #require(await streams.next()))
    #expect(next?.name == "b.txt")
    #expect(Self.ended(reports)["a.txt"] == .unanswered)
  }

  @Test("a drop sent whole before its link went is never sent afresh once the other Mac no longer holds it")
  func sentWholeNotSentAgain() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    let (first, firstHost, closeFirst) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var firstStreams = firstHost.fileStreams()
      .makeAsyncIterator()
    let firstServing = Task { await transfers.serve(first) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2))
    // The whole of it arrives, and the link goes before its landing is said.
    _ = try? await Self.land(try #require(await firstStreams.next()), before: { closeFirst() })
    await firstServing.value
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    let resuming = try #require(await streams.next())
    guard case .resume = try await resuming.next() else {
      Issue.record("no resume came")
      return
    }
    try await resuming.send(.refuse(.gone))
    try await resuming.finish()
    await resuming.end()
    let next = try await Self.land(try #require(await streams.next()))
    #expect(next?.name == "b.txt")
    #expect(Self.ended(reports)["a.txt"] == .unanswered)
  }

  @Test("a drop the other Mac keeps losing goes again from the start once on a session, then ends as dropped")
  func notHeldAgain() async throws {
    let reports = Told<TransferReport>()
    // The other Mac answers each time, so no quiet limit ends it.
    let transfers = Transfers(
      source: Self.tree().source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { reports.record($0) }
    )
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    // Each time, the shared Mac takes it, its stream ends partway, and asked to take it up, it no longer holds it.
    for _ in 0..<2 {
      let offered = try #require(await streams.next())
      guard case .offer = try await offered.next() else {
        Issue.record("no offer came")
        return
      }
      try await offered.send(.accept)
      _ = try await offered.next()
      await offered.end()
      let resuming = try #require(await streams.next())
      guard case .resume = try await resuming.next() else {
        Issue.record("no resume came")
        return
      }
      try await resuming.send(.refuse(.gone))
      try await resuming.finish()
      await resuming.end()
    }
    await reports.until { Self.ended(reports)["a.txt"] != nil }
    #expect(Self.ended(reports) == ["a.txt": .dropped])
  }

  @Test("a drop waiting for the connection can be cancelled, and the other Mac is told once it is back")
  func cancelledWaiting() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    let partial = try await cutFirst(transfers)
    transfers.cancel()
    #expect(Self.ended(reports) == ["a.txt": .failed(.cancelled)])
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = transfers.serve(viewer)
    defer { close() }
    let told = try #require(await streams.next())
    #expect(try await told.next() == .resume(FileResume(offer: partial.offer)))
    #expect(try await told.next() == .failed(.cancelled))
    try await told.finish()
    await told.end()
    _ = try await Self.land(try #require(await streams.next()))
  }
}
