import EchoLink
import EchoTestClock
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
    #expect(await fetches.take(keys.viewer, offer: offer) != nil)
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
    let (_, ticket) = try #require(await fetches.take(keys.viewer, offer: offer))
    let gate = InputGate(true)
    let resume = FileResume(offer: offer)
    let heard = try await served(.resume(resume), .resume(resume), gate: gate, fetches: fetches) {
      for await _ in waits {
        break
      }
      gate.close()
      await fetches.end(ticket, keeping: (offered, offer))
    }
    #expect(heard == nil)
    #expect(await fetches.take(keys.viewer, offer: offer) != nil)
  }

  // Serves `opening`, sent by the viewer as `message`, through the files of a session behind `gate` whose fetches
  // `fetches` holds; `during` runs once it is handed over. What the viewer heard first; nil once the stream ended.
  private func served(
    _ message: FileMessage,
    _ opening: Offers.Opening,
    gate: InputGate,
    fetches: HeldTransfers<Offered>,
    during: @Sendable () async -> Void = {}
  ) async throws -> FileMessage? {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let session = Self.made(host, fetches: fetches)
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
    await during()
    open.finish()
    await serving
    let heard = try? await stream.next()
    await stream.end()
    close()
    return heard ?? nil
  }

  // A session on `host` whose fetches `fetches` holds; never run.
  private static func made(_ host: Link, fetches: HeldTransfers<Offered>) -> HostSession {
    HostSession(
      link: host,
      capturing: FakeScreen().capturing,
      posting: FakeHands().posting,
      sounding: .none,
      mayControl: true,
      waits: HostSession.Waits(
        pause: ManualClock.never,
        pace: ManualClock.never,
        quiet: ManualClock.never,
        elapsed: { .zero },
        drag: ManualClock.never
      ),
      ties: HostSession.Ties(
        ended: AsyncStream { _ in },
        after: nil,
        retire: { _ in },
        told: { _ in },
        arrived: { _, _ in },
        sent: { _, _ in },
        routes: nil,
        tailnetMacs: nil,
        soundGrant: SoundGrant(leave: true)
      ),
      files: HostSession.Files(
        landing: .refusing,
        drops: HeldTransfers(pause: ManualClock.never, discard: { $0.discard() }),
        fetches: fetches,
        source: files.source
      )
    )
  }
}
