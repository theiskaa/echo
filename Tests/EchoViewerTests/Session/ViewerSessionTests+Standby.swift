import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

extension ViewerSessionTests {
  @Test("a link silent for three quarters of a second hands over to a standby that connects while it is still silent")
  func handsOver() async throws {
    let (viewer, _, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let standbyKey = KeyHash.sample("standby")
    let (standby, _, closeStandby) = Link.memoryPair(viewer: viewerKey, host: standbyKey)
    let clock = ManualClock()
    let session = try makeSession(clock: clock) { _ in }
    async let run = Result { () async throws(LinkError) in
      try await session.run(viewer, name: "work") { _ async throws(LinkError) in standby }
    }
    for _ in 0..<3 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    try await run.get()
    #expect(await session.inHand?.peer == standbyKey)
    close()
    closeStandby()
  }

  @Test("a link silent while a paste's bytes go dials no standby, and is still given up past five seconds")
  func noStandbyWhileSending() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let tree = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)])
    let transfers = Transfers(source: tree.source, pause: { _ in }, report: { _ in })
    let clock = ManualClock()
    let dials = Recorder<Void>()
    let session = try makeSession(clock: clock, transfers: transfers) { _ in }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    async let run = Result { () async throws(LinkError) in
      try await session.run(viewer, name: "work") { _ async throws(LinkError) in
        dials.record(())
        throw .closed
      }
    }
    try await host.control.send(.notice(.locked))
    // A paste goes only while a session serves.
    await eventually { transfers.isServing }
    transfers.paste([URL(filePath: "/d/a.txt")])
    // The offer is never answered, so the transfer stays on its way.
    let stream = try #require(await streams.next())
    _ = try await stream.next()
    #expect(transfers.isSendingPaste)
    // Just past five seconds, a quarter second at a time; the session then ends by itself.
    for _ in 0..<21 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    let ended = await run
    #expect(throws: LinkError.closed) { try ended.get() }
    #expect(dials.all.isEmpty)
    close()
  }

  @Test("a standby that connects after the link answered again is let go, and the session goes on on its link")
  func standbyLetGo() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (standby, _, closeStandby) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let clock = ManualClock()
    let (dials, dial) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
    let session = try makeSession(clock: clock) { _ in }
    async let run = Result { () async throws(LinkError) in
      try await session.run(viewer, name: "work") { _ async throws(LinkError) in
        await withCheckedContinuation { dial.yield($0) }
        return standby
      }
    }
    for _ in 0..<3 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    var dialling = dials.makeAsyncIterator()
    let dialled = await dialling.next()
    try await host.control.send(.clockReply(ClockReply(id: 1, sent: 1, received: 2, replied: 2)))
    await loopsAsleep(on: clock)
    clock.advance(by: .milliseconds(250))
    await loopsAsleep(on: clock)
    dialled?.resume()
    await loopsAsleep(on: clock)
    close()
    let ended = await run
    #expect(throws: LinkError.closed) { try ended.get() }
    closeStandby()
  }

  @Test("a session on a standby lets go of everything first, and input queued before it got in never goes")
  func standbyStartsWithLetGo() async throws {
    let (standby, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work", key: hostKey, mayConnectHere: false))
    let session = try makeSession(store: store) { _ in }
    session.send(.key(try #require(Key(code: 1, down: true, modifiers: []))))
    async let connect = session.connect(to: "work", called: "work", expecting: hostKey, over: standby) { _ in true }
    try await host.welcome(as: "work")
    var inputs: [InputMessage] = []
    while inputs.count < 2 {
      let message = try await host.input.receive()
      if case .frameAck = message {
        continue
      }
      inputs.append(message)
      if inputs.count == 1 {
        session.send(.key(try #require(Key(code: 2, down: true, modifiers: []))))
      }
    }
    guard case .letGo = inputs.first, case .key(let key) = inputs.last else {
      Issue.record("the first input on the standby wasn't a let go")
      return
    }
    #expect(key.code == 2)
    close()
    _ = await connect
  }

  @Test(
    "a session hands its silent link over, closing it from here rather than keeping it, and returns the standby, keeping none"
  )
  func connectHandsOver() async throws {
    let quieted = Mutex(0)
    let (viewer, host, close) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let standbyKey = KeyHash.sample("standby")
    let (standby, _, closeStandby) = Link.memoryPair(viewer: viewerKey, host: standbyKey)
    let dials = Mutex(0)
    let clock = ManualClock()
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work", key: hostKey, mayConnectHere: false))
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { _, _, _, _, _ in
        let count = dials.withLock { dials in
          dials += 1
          return dials
        }
        return count == 1 ? viewer : standby
      },
      report: { _ in }
    )
    async let connect = session.connect(to: "work", called: "work", expecting: hostKey) { _ in true }
    try await host.welcome(as: "work")
    for _ in 0..<3 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    guard case .handedOver(let next, _) = await connect else {
      Issue.record("not handed over")
      return
    }
    #expect(next.peer == standbyKey)
    #expect(await session.inHand == nil)
    #expect(quieted.withLock { $0 } == 0)
    close()
    closeStandby()
  }

  @Test("a standby that took over leaves the Mac remembered where the standby was reached, never at the address asked")
  func standbyRemembered() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let session = try makeSession(store: store) { _ in }
    var standby = viewer
    standby.dialledAt = "work.local"
    async let connect = session.connect(to: "100.64.0.2", called: "work", expecting: hostKey, over: standby) { _ in
      true
    }
    try await host.welcome(as: "work")
    _ = try await host.control.receive()
    close()
    _ = await connect
    #expect(await store.mac(with: hostKey)?.address == "work.local")
  }

  @Test("a Mac reached at its route is dialled there first for its standby, then where it is kept")
  func standbyRouteFirst() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (standby, _, closeStandby) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 5]))
    try await store.keepRoutes([route], for: hostKey)
    let dialled = Recorder<String>()
    let clock = ManualClock()
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { address, _, _, _, _ throws(LinkError) in
        dialled.record(address)
        guard address == "100.64.0.5" else {
          throw .unreachable(address)
        }
        return dialled.all.count <= 2 ? viewer : standby
      },
      report: { _ in }
    )
    async let connect = session.connect(to: "work.local", called: "work", expecting: hostKey) { _ in true }
    // The route is dialled a head start after the address asked.
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    try await host.welcome(as: "work")
    for _ in 0..<3 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    await eventually { dialled.all.count > 2 }
    #expect(dialled.all[2] == "100.64.0.5")
    close()
    closeStandby()
    _ = await connect
    #expect(await store.mac(with: hostKey)?.address == "work.local")
  }

  // A session on `viewer` whose standby dial waits for the test, then connects `standby`; and the dial waiting.
  private func heldStandby(
    _ viewer: Link,
    _ standby: Link,
    clock: ManualClock
  ) async throws -> (ViewerSession, AsyncStream<CheckedContinuation<Void, Never>>) {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work", key: hostKey, mayConnectHere: false))
    let (dials, dial) = AsyncStream<CheckedContinuation<Void, Never>>.makeStream()
    let dialled = Mutex(0)
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { _, _, _, _, _ in
        let count = dialled.withLock { dialled in
          dialled += 1
          return dialled
        }
        guard count > 1 else {
          return viewer
        }
        await withCheckedContinuation { dial.yield($0) }
        return standby
      },
      report: { _ in }
    )
    return (session, dials)
  }

  @Test("a standby that connects once the session is cancelled is closed, and the session doesn't hand over")
  func standbyAfterCancel() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (standby, standbyHost, closeStandby) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let clock = ManualClock()
    let (session, dials) = try await heldStandby(viewer, standby, clock: clock)
    // Unstructured: the test cancels the visit itself, as its owner would.
    let connecting = Task { await session.connect(to: "work", called: "work", expecting: hostKey) { _ in true } }
    try await host.welcome(as: "work")
    for _ in 0..<3 {
      await loopsAsleep(on: clock)
      clock.advance(by: .milliseconds(250))
    }
    var dialling = dials.makeAsyncIterator()
    let dialled = await dialling.next()
    connecting.cancel()
    dialled?.resume()
    let end = await connecting.value
    if case .handedOver = end {
      Issue.record("handed over a standby that connected after the cancel")
    }
    await standbyHost.untilClosed()
    close()
    closeStandby()
  }

  @Test("a standby in hand as the Mac says goodbye is let go, and held no longer, as the session ends as the Mac said")
  func standbyLetGoAtGoodbye() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (standby, standbyHost, closeStandby) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    try await host.control.send(.notice(.ended))
    await #expect(throws: LinkError.closed) {
      try await session.run(viewer, name: "work")
    }
    // A standby took over just as the goodbye was read.
    let end = await Self.ended(.failure(.closed), holding: standby, in: session)
    if case .handedOver = end {
      Issue.record("handed over to a standby once the Mac said goodbye")
    }
    #expect(await session.inHand == nil)
    await standbyHost.untilClosed()
    close()
    closeStandby()
  }

  // How the session ends with `standby` in hand.
  private static func ended(
    _ visited: Result<Void, LinkError>,
    holding standby: Link,
    in session: isolated ViewerSession
  ) -> SessionEnd {
    session.inHand = standby
    return session.ended(visited)
  }
}
