import EchoTestClock
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoLink
@testable import EchoViewer

extension ViewerSessionTests {
  @Test("a Mac that doesn't let this one in is not remembered")
  func notRemembered() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    let session = try makeSession(store: store, dial: { _, _, _, _, _ in viewer }, report: { _ in })
    async let refuse: Void = {
      _ = try? await host.control.receive()
      close()
    }()
    let end = await session.connect(to: "work", called: "work", expecting: nil) { _ in true }
    await refuse
    guard case .ended(.refused("work"), inFor: nil) = end else {
      Issue.record("not refused")
      return
    }
    #expect(await store.macs.isEmpty)
  }

  @Test("a session cancelled as it reaches the Mac ends the link there, though nothing has read it yet")
  func cancelledAsReachedEndsLink() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let session = try makeSession(
      dial: { _, _, _, _, _ in
        // The task that dials is the session's own, cancelled as the link comes, as a visit paused then is.
        withUnsafeCurrentTask { $0?.cancel() }
        return viewer
      },
      report: { _ in }
    )
    async let connect = session.connect(to: "work", called: "work", expecting: nil) { _ in true }
    _ = await connect
    #expect(host.hasEnded)
  }

  @Test("a Mac paired under one address is known under another, by the key its handshake proved")
  func knownByKey() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work", key: hostKey, mayConnectHere: false))
    let reports = Mutex<[ViewerState]>([])
    let session = try makeSession(
      store: store,
      dial: { _, _, _, _, _ in viewer },
      report: { state in reports.withLock { $0.append(state) } }
    )
    async let connect: SessionEnd = session.connect(to: "100.64.187.73", called: "100.64.187.73", expecting: nil) {
      _ in true
    }
    try await host.welcome(as: "work")
    _ = try await host.control.receive()
    close()
    _ = await connect
    let connected = reports.withLock { states in
      states.contains { if case .connected = $0 { true } else { false } }
    }
    #expect(connected)
  }

  @Test("a paired Mac opened at an address gone dead is also dialled where it is kept, after a head start")
  func keptAddressDialled() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let clock = ManualClock()
    let dialled = Recorder<String>()
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { address, _, _, _, _ throws(LinkError) in
        dialled.record(address)
        throw .unreachable(address)
      },
      report: { _ in }
    )
    async let connect = session.connect(to: "100.64.0.2", called: "work", expecting: hostKey) { _ in true }
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    _ = await connect
    #expect(dialled.all == ["100.64.0.2", "work.local"])
  }

  @Test("a Mac reached where it is kept after the address asked failed stays remembered where it was reached")
  func rememberedWhereReached() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let clock = ManualClock()
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { address, _, _, _, _ throws(LinkError) in
        guard address == "work.local" else {
          throw .unreachable(address)
        }
        return viewer
      },
      report: { _ in }
    )
    async let connect = session.connect(to: "100.64.0.2", called: "work", expecting: hostKey) { _ in true }
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    try await host.welcome(as: "work")
    _ = try await host.control.receive()
    close()
    _ = await connect
    #expect(await store.mac(with: hostKey)?.address == "work.local")
  }

  @Test("a Mac opened at its route stays remembered at the address it was paired at")
  func rememberedWhereItWas() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    try await store.keepRoutes([try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))], for: hostKey)
    let session = try makeSession(store: store, dial: { _, _, _, _, _ in viewer }, report: { _ in })
    async let connect = session.connect(to: "100.101.102.103", called: "work", expecting: hostKey) { _ in true }
    try await host.welcome(as: "work")
    _ = try await host.control.receive()
    close()
    _ = await connect
    #expect(await store.mac(with: hostKey)?.address == "work.local")
  }

  @Test("a Mac paired at this address is dialled for its key even when none is given, as on a reconnect after pairing")
  func pinnedAfterPairing() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work", key: hostKey, mayConnectHere: false))
    let asked = Mutex<KeyHash?>(nil)
    let session = try makeSession(
      store: store,
      dial: { _, _, _, key, _ throws(LinkError) in
        asked.withLock { $0 = key }
        throw .closed
      },
      report: { _ in }
    )
    _ = await session.connect(to: "work", called: "work", expecting: nil) { _ in true }
    #expect(asked.withLock { $0 } == hostKey)
  }

  @Test("a paired Mac with a route is dialled at both")
  func dialledAtRoute() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    try await store.keepRoutes([route], for: hostKey)
    let clock = ManualClock()
    let dialled = Recorder<String>()
    let pinned = Recorder<KeyHash?>()
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { address, name, _, key, _ throws(LinkError) in
        dialled.record(address)
        pinned.record(key)
        throw .unreachable(name)
      },
      report: { _ in }
    )
    async let connected = session.connect(to: "work.local", called: "work", expecting: hostKey) { _ in true }
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    _ = await connected
    #expect(dialled.all == ["work.local", "100.101.102.103"])
    #expect(pinned.all == [hostKey, hostKey])
  }

  @Test("a scanned Mac is dialled at its host and at its route before it is paired, each pinned to the code's key")
  func scannedDialledAtBoth() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    let invite = Invite.sample(for: hostKey, route: route)
    let clock = ManualClock()
    let dialled = Recorder<String>()
    let pinned = Recorder<KeyHash?>()
    let session = try makeSession(
      clock: clock,
      dial: { address, name, _, key, _ throws(LinkError) in
        dialled.record(address)
        pinned.record(key)
        throw .unreachable(name)
      },
      report: { _ in }
    )
    let address = try #require(invite.address)
    async let connected = session.connect(to: address, called: "Studio", expecting: nil, invite: invite) { _ in true }
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    _ = await connected
    #expect(dialled.all == ["studio.local", "100.101.102.103"])
    #expect(pinned.all == [hostKey, hostKey])
  }

  @Test("a scanned Mac whose route won is paired by its proof, with no code compared, and remembered at its host")
  func scannedRememberedAtHost() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    let invite = Invite.sample(for: hostKey, route: route)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    let clock = ManualClock()
    let reports = Recorder<ViewerState>()
    let compared = Recorder<PairingCode>()
    let session = try makeSession(
      clock: clock,
      store: store,
      dial: { address, name, _, _, _ throws(LinkError) in
        guard address == "100.101.102.103" else {
          throw .unreachable(name)
        }
        return viewer
      },
      report: { reports.record($0) }
    )
    let address = try #require(invite.address)
    async let connected = session.connect(to: address, called: "Studio", expecting: nil, invite: invite) { code in
      compared.record(code)
      return true
    }
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    try await allowScan(on: host)
    close()
    _ = await connected
    #expect(await store.mac(with: hostKey)?.address == "studio.local")
    #expect(reports.all.contains(.asking))
    #expect(compared.all.isEmpty)
  }

  @Test("a scanned Mac with no local host name is dialled once, at its route, and remembered there")
  func scannedRememberedAtRoute() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    let invite = Invite.sample(for: hostKey, host: nil, route: route)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    let dialled = Recorder<String>()
    let session = try makeSession(
      store: store,
      dial: { address, _, _, _, _ in
        dialled.record(address)
        return viewer
      },
      report: { _ in }
    )
    let address = try #require(invite.address)
    async let connected = session.connect(to: address, called: "Studio", expecting: nil, invite: invite) { _ in true }
    try await allowScan(on: host)
    close()
    _ = await connected
    #expect(dialled.all == ["100.101.102.103"])
    #expect(await store.mac(with: hostKey)?.address == "100.101.102.103")
  }

  @Test("a Mac that says the scanned code is good no more ends the session with that, and isn't remembered")
  func scannedSpent() async throws {
    let invite = Invite.sample(for: hostKey)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    let session = try makeSession(store: store, dial: { _, _, _, _, _ in viewer }, report: { _ in })
    let address = try #require(invite.address)
    async let connected = session.connect(to: address, called: "Studio", expecting: nil, invite: invite) { _ in true }
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    _ = try await host.control.receive()
    try await host.control.send(.inviteSpent(.used))
    guard case .ended(.inviteSpent("Studio", used: true), inFor: nil) = await connected else {
      Issue.record("not told the code was used")
      close()
      return
    }
    #expect(await store.macs.isEmpty)
    close()
  }

  @Test(
    "a scanned code with another key than the Mac paired at its host or route never takes that Mac's place quietly",
    arguments: ["studio.local", "Studio.local", "100.101.102.103"]
  )
  func scannedOverPaired(_ pairedAt: String) async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "Studio", address: pairedAt, key: hostKey, mayConnectHere: false))
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    let forged = Invite.sample(for: KeyHash.sample("someone else"), route: route)
    let dialled = Recorder<String>()
    let session = try makeSession(
      store: store,
      dial: { address, name, _, _, _ throws(LinkError) in
        dialled.record(address)
        throw .unreachable(name)
      },
      report: { _ in }
    )
    let end = await session.connect(to: "studio.local", called: "Studio", expecting: nil, invite: forged) { _ in true }
    guard case .ended(.otherMacPaired("Studio"), inFor: nil) = end else {
      Issue.record("not ended as a code for another Mac: \(end)")
      return
    }
    #expect(dialled.all.isEmpty)
    #expect(await store.mac(with: hostKey)?.address == pairedAt)
    #expect(await store.macs.count == 1)
  }

  @Test("a paired Mac's own code opens it, though another paired Mac is stored where the code says its Mac is")
  func ownCodeBesideAnother() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    let other = PairedMac(name: "Desk", address: "studio.local", key: .sample("Desk"), mayConnectHere: false)
    try await store.remember(PairedMac(name: "Studio", address: "office.local", key: hostKey, mayConnectHere: false))
    try await store.remember(other)
    let dialled = Recorder<String>()
    let session = try makeSession(
      store: store,
      dial: { address, name, _, _, _ throws(LinkError) in
        dialled.record(address)
        throw .unreachable(name)
      },
      report: { _ in }
    )
    let invite = Invite.sample(for: hostKey, host: "studio.local")
    let end = await session.connect(to: "office.local", called: "Studio", expecting: hostKey, invite: invite) { _ in
      true
    }
    guard case .ended(.unreachable, inFor: nil) = end else {
      Issue.record("not dialled: \(end)")
      return
    }
    #expect(dialled.all == ["office.local"])
    #expect(await store.mac(with: other.key) == other)
  }

  @Test("an invite for another key than the one the visit expects is refused, never dialled and never paired by code")
  func scannedForAnotherKey() async throws {
    let dialled = Recorder<String>()
    let session = try makeSession(
      dial: { address, name, _, _, _ throws(LinkError) in
        dialled.record(address)
        throw .unreachable(name)
      },
      report: { _ in }
    )
    let invite = Invite.sample(for: KeyHash.sample("another Mac"))
    let end = await session.connect(to: "studio.local", called: "Studio", expecting: hostKey, invite: invite) { _ in
      true
    }
    guard case .ended(.otherMacPaired("Studio"), inFor: nil) = end else {
      Issue.record("not ended as a code for another Mac: \(end)")
      return
    }
    #expect(dialled.all.isEmpty)
  }

  // The Mac's side of a scan, by hand: the hello heard, the proof taken, and the device allowed.
  private func allowScan(on host: Link) async throws {
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairInvite = try await host.control.receive() else {
      Issue.record("no proof came")
      return
    }
    try await host.control.send(.pairResult(PairResult(allowed: true)))
    _ = try await host.control.receive()
  }

  @Test("a Mac never paired is dialled where it was asked")
  func neverPairedDialledOnce() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))
    try await store.keepRoutes([route], for: hostKey)
    let dialled = Recorder<String>()
    let session = try makeSession(
      store: store,
      dial: { address, _, _, _, _ throws(LinkError) in
        dialled.record(address)
        throw .closed
      },
      report: { _ in }
    )
    _ = await session.connect(to: "studio.local", called: "studio", expecting: nil) { _ in true }
    #expect(dialled.all == ["studio.local"])
  }
}
