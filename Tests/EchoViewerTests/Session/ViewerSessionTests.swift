import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

// A wait for what never comes is cancelled at the time limit, which fails the test that waited.
@Suite(.timeLimit(.minutes(1)))
struct ViewerSessionTests {
  let seal = TestSeal.make()
  let viewerKey = KeyHash.sample("viewer")
  let hostKey = KeyHash.sample("host")

  @Test("a connected viewer reports the display it is told about, notices, and the round trip while stats show")
  func connected() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Told<ViewerState>()
    let session = try makeSession { reports.record($0) }
    session.showStats(true)
    async let run: Void? = try? session.run(viewer, name: "work")
    let display = DisplayInfo.retina(id: 1, name: "", width: 1728, height: 1117)
    try await host.control.send(.displays(Displays(firstOf: [display])))
    guard case .clockProbe(let probe) = try await host.control.receive() else {
      Issue.record("no clock probe")
      return
    }
    try await host.control.send(.clockReply(ClockReply(id: probe.id, sent: probe.sent, received: 5, replied: 5)))
    try await host.control.send(.notice(.locked))
    await reports.until {
      guard case .connected(let watching) = reports.last else {
        return false
      }
      return watching.locked
    }
    close()
    _ = await run
    guard case .connected(let watching) = reports.last else {
      Issue.record("not connected")
      return
    }
    #expect(watching.display == display)
    #expect(watching.roundTrip != nil)
    #expect(watching.locked)
  }

  @Test("five seconds without a clock reply give the link up, so the visit connects again rather than waiting on QUIC")
  func deadLink() async throws {
    let (viewer, _, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let clock = ManualClock()
    let session = try makeSession(clock: clock) { _ in }
    async let run = Result { () async throws(LinkError) in try await session.run(viewer, name: "work") }
    // Just past five seconds, a quarter second at a time; the session then ends by itself.
    await advance(clock, quarters: 21)
    let ended = await run
    #expect(throws: LinkError.closed) { try ended.get() }
    close()
  }

  @Test("a message only a viewer sends, from the shared Mac, ends the session")
  func wrongSender() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    async let run = Result { () async throws(LinkError) in try await session.run(viewer, name: "work") }
    try await host.control.send(.tailnetWanted(TailnetWanted()))
    let ended = await run
    #expect(throws: LinkError.garbled) { try ended.get() }
    close()
  }

  @Test("a control message of a kind a later shared Mac added is dropped, and the session reads on")
  func laterKindDropped() async throws {
    let (viewer, host, close, toViewer, _) = Link.rawPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    // Kind 200, with three bytes of body.
    try toViewer(Data([3, 0, 0, 0, 200, 1, 2, 3]))
    async let run: Void? = try? session.run(viewer, name: "work")
    let reply = try await probe(on: host)
    #expect(reply.id == 7)
    close()
    _ = await run
  }

  @Test("the shared Mac's clock probes are answered at once, with its own send time back")
  func answersProbes() async throws {
    let session = try makeSession { _ in }
    try await withSession(session) { host in
      let reply = try await probe(on: host)
      #expect(reply.id == 7)
      #expect(reply.sent == 42)
    }
  }

  @Test("input sent from the viewer leaves stamped with when it was sent, so the shared Mac can judge it")
  func stamped() async throws {
    let session = try makeSession { _ in }
    try await withSession(session) { host in
      let before = HostTime.now()
      session.send(.key(try #require(Key(code: 1, down: true, modifiers: []))))
      var sent: UInt64?
      while sent == nil {
        let message = try await host.input.receive()
        sent = message.sent
      }
      #expect(try #require(sent) >= before)
      #expect(try #require(sent) <= HostTime.now())
    }
  }

  @Test("a second without a clock reply pauses the picture, and one as quick as ever brings it back, not one held up")
  func silence() async throws {
    let reports = Told<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock) { reports.record($0) }
    try await withSession(session) { host in
      let watching = { @Sendable () -> Watching? in
        guard case .connected(let watching) = reports.last else {
          return nil
        }
        return watching
      }
      let silent = { @Sendable () -> Bool? in watching()?.silent }
      await reports.until { silent() == false }
      // All three of the session's loops asleep before each step (probes, stats, silence), so none misses one.
      await advance(clock, quarters: 6)
      await reports.until { silent() == true }
      // What the Mac said during the stall comes behind the replies it held up, and is heard first.
      try await host.control.send(.clockReply(ClockReply(id: 1, sent: 1, received: 2, replied: 2)))
      try await host.control.send(.notice(.locked))
      await reports.until { watching()?.locked == true }
      #expect(silent() == true)
      let now = HostTime.now()
      try await host.control.send(.clockReply(ClockReply(id: 2, sent: now, received: 2, replied: 2)))
      await reports.until { silent() == false }
      #expect(silent() == false)
    }
  }

  @Test(
    "a silence just over a second that no check found pauses nothing, and is over at a quick reply or the next check",
    arguments: [true, false]
  )
  func repliesLate(quick: Bool) async throws {
    let reports = Told<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock) { reports.record($0) }
    try await withSession(session) { host in
      let watched = { @Sendable () -> [Watching] in
        reports.all.compactMap { if case .connected(let watching) = $0 { watching } else { nil } }
      }
      await reports.until { !watched().isEmpty }
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(100))
      try await host.control.send(.clockReply(ClockReply(id: 1, sent: HostTime.now(), received: 2, replied: 2)))
      try await host.control.send(.typesLate(TypesLate()))
      await reports.until { watched().last?.typesLate == true }
      // The last check before the next reply, at a second, finds nine tenths of one without any.
      for step in [150, 250, 250, 250, 200] {
        await loopsAsleep(on: clock)
        clock.advance(by: .milliseconds(step))
      }
      try await host.control.send(.clockReply(ClockReply(id: 2, sent: 1, received: 2, replied: 2)))
      try await host.control.send(.notice(.locked))
      await reports.until { watched().last?.locked == true }
      #expect(watched().last?.repliesLate == true)
      if quick {
        try await host.control.send(.clockReply(ClockReply(id: 3, sent: HostTime.now(), received: 2, replied: 2)))
      } else {
        await loopsAsleep(on: clock)
        clock.advance(by: .milliseconds(250))
      }
      await reports.until { watched().last?.repliesLate == false }
      let all = watched()
      #expect(!all.contains { $0.silent })
    }
  }

  @Test("told the session ended, the viewer shows it and leaves at once, without the shared Mac closing the link")
  func endedLeaves() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Mutex<[ViewerState]>([])
    let session = try makeSession { state in reports.withLock { $0.append(state) } }
    try await host.control.send(.notice(.ended))
    await #expect(throws: LinkError.closed) {
      try await session.run(viewer, name: "work")
    }
    guard case .connected(let watching) = reports.withLock({ $0.last }) else {
      Issue.record("the ending wasn't shown")
      close()
      return
    }
    #expect(watching.ended)
    close()
  }

  @Test("a session the other Mac ended keeps its link, with its pings stopped, rather than letting it go")
  func keepsALinkEndedThere() async throws {
    let quieted = Mutex(0)
    let (viewer, host, close) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let session = try makeSession(dial: { _, _, _, _, _ in viewer }, report: { _ in })
    async let leave: Void = {
      _ = try? await host.control.receive()
      close()
    }()
    _ = await session.connect(to: "work", called: "work", expecting: nil) { _ in true }
    await leave
    #expect(quieted.withLock { $0 } == 1)
  }

  @Test("cancelled once in, the session ends as closed here and lets its link go rather than keeping it")
  func cancelledOnceIn() async throws {
    let quieted = Mutex(0)
    let (viewer, host, close) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let store = try await pairedStore(at: "work")
    let isIn = Told<Bool>()
    let session = try makeSession(
      store: store,
      dial: { _, _, _, _, _ in viewer },
      report: { state in
        if case .connected = state {
          isIn.record(true)
        }
      }
    )
    let visit = Task { await session.connect(to: "work", called: "work", expecting: hostKey) { _ in true } }
    try await host.welcome(as: "work")
    await isIn.until { isIn.last == true }
    visit.cancel()
    guard case .ended(.closed, inFor: .some) = await visit.value else {
      Issue.record("not ended as closed")
      return
    }
    #expect(quieted.withLock { $0 } == 0)
    close()
  }

  @Test("a session keeps what counts its link's data, from the Mac letting it in to after the link has gone")
  func tally() async throws {
    let (viewer, _, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Told<ViewerState>()
    let session = try makeSession { reports.record($0) }
    #expect(session.tally == nil)
    async let run: Void? = try? session.run(viewer, name: "work")
    await reports.until { reports.last != nil }
    #expect(session.tally === viewer.tally)
    close()
    _ = await run
    #expect(session.tally === viewer.tally)
  }

  @Test("the routes the shared Mac tells are kept with it, each telling in place of the last")
  func keepsRoutes() async throws {
    let store = try await pairedStore(at: "work.local")
    let session = try makeSession(store: store) { _ in }
    try await withSession(session) { host in
      let route = try #require(TailnetRoute(.name, bytes: Array("work.example.ts.net".utf8)))
      try await host.control.send(.routes(Routes(firstOf: [route])))
      await eventually { await store.mac(with: hostKey)?.routes == [route] }
      try await host.control.send(.routes(Routes(firstOf: [])))
      await eventually { await store.mac(with: hostKey)?.routes == [] }
      #expect(await store.mac(with: hostKey)?.address == "work.local")
    }
  }

  @Test("of the routes the shared Mac tells, only a tailnet device's own are kept: no address written as a name")
  func keepsOnlyTailnetRoutes() async throws {
    let store = try await pairedStore(at: "work.local")
    let session = try makeSession(store: store) { _ in }
    try await withSession(session) { host in
      let outside = try #require(TailnetRoute(.name, bytes: Array("8.8.8.8".utf8)))
      let route = try #require(TailnetRoute(.name, bytes: Array("work.example.ts.net".utf8)))
      try await host.control.send(.routes(Routes(firstOf: [outside, route])))
      await eventually { await store.mac(with: hostKey)?.routes.isEmpty == false }
      #expect(await store.mac(with: hostKey)?.routes == [route])
    }
  }

  @Test("the Mac's pointer shape and an action refused there are told on their own, never reporting the session")
  func toldApart() async throws {
    let reports = Told<ViewerState>()
    let shapes = Told<PointerShape>()
    let refusals = Recorder<SystemAction>()
    let session = try makeSession(
      pointerShape: { shapes.record($0) },
      refused: { refusals.record($0) },
      report: { reports.record($0) }
    )
    try await withSession(session) { host in
      let display = DisplayInfo.retina(id: 1, name: "", width: 1728, height: 1117)
      try await host.control.send(.displays(Displays(firstOf: [display])))
      await reports.until {
        guard case .connected(let watching) = reports.last else {
          return false
        }
        return watching.display == display
      }
      let before = reports.all.count
      try await host.control.send(.pointerShape(.iBeam))
      try await host.control.send(.actionOff(ActionOff(.notificationCenter)))
      try await host.control.send(.pointerShape(.arrow))
      await shapes.until { shapes.all.count == 2 }
      #expect(shapes.all == [.iBeam, .arrow])
      #expect(refusals.all == [.notificationCenter])
      #expect(reports.all.count == before)
    }
  }

  @Test("the Mac's word that nothing was copied answers only the newest let go sent, however many went before")
  func nothingCopiedAnswersNewest() throws {
    let session = try makeSession { _ in }
    session.send(.letGo(LetGo()))
    #expect(session.answersNewest(NothingCopied(heard: 1)))
    session.send(.letGo(LetGo()))
    #expect(!session.answersNewest(NothingCopied(heard: 1)))
    #expect(session.answersNewest(NothingCopied(heard: 2)))
  }

  private func probe(on host: Link) async throws -> ClockReply {
    try await host.control.send(.clockProbe(ClockProbe(id: 7, sent: 42)))
    while true {
      if case .clockReply(let answer) = try await host.control.receive() {
        return answer
      }
    }
  }

  func pairedStore(at address: String) async throws -> PairedMacsStore {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: address, key: hostKey, mayConnectHere: false))
    return store
  }

  func withSession(_ session: ViewerSession, _ body: (Link) async throws -> Void) async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let run: Void? = try? session.run(viewer, name: "work")
    do {
      defer { close() }
      try await body(host)
    }
    _ = await run
  }

  func advance(_ clock: ManualClock, quarters: Int) async {
    for _ in 0..<quarters {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
  }

  // Waits until the session's three loops sleep: its clock probes, its stats tick and its silence check.
  func loopsAsleep(on clock: ManualClock, sourceLocation: SourceLocation = #_sourceLocation) async {
    await clock.until(
      asleep: ViewerSession.probeInterval,
      ViewerSession.statsInterval,
      ViewerSession.silenceCheck,
      sourceLocation: sourceLocation
    )
  }

  func makeSession(
    clock: ManualClock = ManualClock(),
    store: PairedMacsStore? = nil,
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed },
    pointerShape: (@Sendable (PointerShape) -> Void)? = nil,
    focus: (@Sendable (Focus) -> Void)? = nil,
    refused: @escaping @Sendable (SystemAction) -> Void = { _ in },
    awake: AwakeRule = .activities,
    transfers: Transfers? = nil,
    report: @escaping @Sendable (ViewerState) -> Void
  ) throws -> ViewerSession {
    let identity = Identity.sample("Home")
    return ViewerSession(
      identity: identity,
      name: "Home",
      device: .mac,
      store: store ?? PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: clock,
      copied: { _ in },
      pointerShape: pointerShape,
      focus: focus,
      refused: refused,
      transfers: transfers,
      dial: dial,
      awake: awake,
      report: report
    )
  }
}
