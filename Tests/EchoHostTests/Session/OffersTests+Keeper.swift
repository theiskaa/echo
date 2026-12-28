import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost

// A fetch begun or taken up as its session is handed over, against what the keeper holds for the next session.
extension OffersTests {
  private static func offer() throws -> FileOffer {
    try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: 4, name: "report.pdf"))
  }

  // The copy of the report, walked as a fetch sends it.
  private static func offered() throws -> Offered {
    guard case .offered(let offered) = Offered.look(at: report, files: files.source) else {
      Issue.record("the copy wasn't offered")
      throw CancellationError()
    }
    return offered
  }

  @Test("a fetch begun once the session is handed over is refused, and what is held for the viewer stays held")
  func fetchWhenClosed() async throws {
    let fetches = HeldTransfers<Offered>(pause: ManualClock.never)
    let offer = try Self.offer()
    let ticket = await fetches.begin(keys.viewer)
    await fetches.end(ticket, keeping: (try Self.offered(), offer))
    let gate = InputGate(true)
    gate.close()
    let fetch = try #require(FileFetch(id: 1))
    let heard = try await served(.fetch(fetch), .fetch(fetch), gate: gate, fetches: fetches)
    #expect(heard == .refuse(.notAllowed))
    #expect(await fetches.take(keys.viewer, offer: offer).taken != nil)
  }

  @Test("a resume whose session is handed over as the keeper gives it the fetch puts the fetch back untouched")
  func resumeClosedWhileTaking() async throws {
    let (waits, wait) = AsyncStream<Void>.makeStream()
    let fetches = HeldTransfers<Offered>(pause: { duration in
      if duration == HeldTransfers<Offered>.settling {
        wait.yield()
      }
      try await ManualClock.never(duration)
    })
    let (offered, offer) = (try Self.offered(), try Self.offer())
    let first = await fetches.begin(keys.viewer)
    await fetches.end(first, keeping: (offered, offer))
    // Under way again, as on a session before that hasn't handed it over yet, so the resume waits for it.
    let (_, ticket) = try #require(await fetches.take(keys.viewer, offer: offer).taken)
    let gate = InputGate(true)
    let resume = try #require(FileResume(offer: offer))
    let heard = try await served(.resume(resume), .resume(resume), gate: gate, fetches: fetches) { _ in
      for await _ in waits {
        break
      }
      gate.close()
      await fetches.end(ticket, keeping: (offered, offer))
    }
    #expect(heard == nil)
    #expect(await fetches.take(keys.viewer, offer: offer).taken != nil)
  }

  @Test("a resume whose viewer goes before it says what it holds keeps the fetch held, to be taken up on the next")
  func resumeGoneBeforeHeld() async throws {
    let fetches = HeldTransfers<Offered>(pause: ManualClock.never)
    let (offered, offer) = (try Self.offered(), try Self.offer())
    let first = await fetches.begin(keys.viewer)
    await fetches.end(first, keeping: (offered, offer))
    let resume = try #require(FileResume(offer: offer))
    // The link goes as the viewer reads back what it kept, so its side ends with nothing said.
    let heard = try await served(.resume(resume), .resume(resume), gate: InputGate(true), fetches: fetches) { viewer in
      try? await viewer.finish()
    }
    #expect(heard == nil)
    #expect(await fetches.take(keys.viewer, offer: offer).taken != nil)
  }

  @Test("a resume waiting for a fetch still under way gives way at once to a newer fetch, and says nothing of it gone")
  func waitingResumeGivesWay() async throws {
    let clock = ManualClock()
    let fetches = HeldTransfers<Offered>(pause: { try await clock.sleep(for: $0) })
    // Under way on a session before, still unwinding, so a resume waits for it.
    _ = await fetches.begin(keys.viewer)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    defer { close() }
    let session = SessionFixture.made(host, fetches: fetches, files: Self.files.source)
    let offers = Offers(for: session, HostSession.Wires(gate: InputGate(true)))
    let (openings, open) = AsyncStream<(SideStream<FileMessage>, Offers.Opening)>.makeStream()
    var streams = host.fileStreams()
      .makeAsyncIterator()
    async let serving: Void = offers.serve(openings, sent: { _, _ in })
    let offer = try Self.offer()
    let resume = try #require(FileResume(offer: offer))
    let resuming = try await viewer.openFileStream()
    try await resuming.send(.resume(resume))
    let resumed = try #require(await streams.next())
    _ = try? await resumed.next()
    open.yield((resumed, .resume(resume)))
    await eventually { clock.sleeping == 1 }
    // The viewer gave that resume up for a newer fetch, which is answered with no time passing.
    let fetch = try #require(FileFetch(id: 1))
    let fetching = try await viewer.openFileStream()
    try await fetching.send(.fetch(fetch))
    let fetched = try #require(await streams.next())
    _ = try? await fetched.next()
    open.yield((fetched, .fetch(fetch)))
    #expect(try await fetching.next() == .refuse(.gone))
    #expect(try await resuming.next() == nil)
    open.finish()
    await serving
    await fetching.end()
    await resuming.end()
  }

  // Serves `opening`, sent by the viewer as `message`, through the files of a session behind `gate` whose fetches
  // `fetches` holds; `during` runs, with the viewer's end of the stream, once it is handed over. What the viewer heard
  // first; nil once the stream ended.
  private func served(
    _ message: FileMessage,
    _ opening: Offers.Opening,
    gate: InputGate,
    fetches: HeldTransfers<Offered>,
    during: @Sendable (SideStream<FileMessage>) async -> Void = { _ in }
  ) async throws -> FileMessage? {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let session = SessionFixture.made(host, fetches: fetches, files: Self.files.source)
    let offers = Offers(for: session, HostSession.Wires(gate: gate))
    let (openings, open) = AsyncStream<(SideStream<FileMessage>, Offers.Opening)>.makeStream()
    let streams = host.fileStreams()
    async let serving: Void = offers.serve(openings, sent: { _, _ in })
    let stream = try await viewer.openFileStream()
    try await stream.send(message)
    for await opened in streams {
      _ = try? await opened.next()
      open.yield((opened, opening))
      break
    }
    await during(stream)
    open.finish()
    await serving
    let heard = try? await stream.next()
    await stream.end()
    close()
    return heard ?? nil
  }
}
