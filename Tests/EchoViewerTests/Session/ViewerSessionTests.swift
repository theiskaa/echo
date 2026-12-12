import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

struct ViewerSessionTests {
  private let seal = TestSeal.make()
  private let viewerKey = KeyHash.sample("viewer")
  private let hostKey = KeyHash.sample("host")

  @Test("a connected viewer reports the display it is told about, notices, and the round trip while stats show")
  func connected() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Mutex<[ViewerState]>([])
    let session = try makeSession { state in reports.withLock { $0.append(state) } }
    session.showStats(true)
    async let run: Link?? = try? session.run(viewer, name: "work")
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 3456, pixelHeight: 2234, pointWidth: 1728, pointHeight: 1117)
    try await host.control.send(.displays(Displays(firstOf: [display])))
    guard case .clockProbe(let probe) = try await host.control.receive() else {
      Issue.record("no clock probe")
      return
    }
    try await host.control.send(.clockReply(ClockReply(id: probe.id, sent: probe.sent, received: 5, replied: 5)))
    try await host.control.send(.notice(.locked))
    await eventually {
      guard case .connected(let watching) = reports.withLock({ $0.last }) else {
        return false
      }
      return watching.locked
    }
    close()
    _ = await run
    guard case .connected(let watching) = reports.withLock({ $0.last }) else {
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
    for _ in 0..<21 {
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(250))
    }
    let ended = await run
    #expect(throws: LinkError.closed) { try ended.get() }
    close()
  }

  @Test("the shared Mac's clock probes are answered at once, with its own send time back")
  func answersProbes() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    async let run: Link?? = try? session.run(viewer, name: "work")
    try await host.control.send(.clockProbe(ClockProbe(id: 7, sent: 42)))
    var reply: ClockReply?
    while reply == nil {
      if case .clockReply(let answer) = try await host.control.receive() {
        reply = answer
      }
    }
    #expect(reply?.id == 7)
    #expect(reply?.sent == 42)
    close()
    _ = await run
  }

  @Test("input sent from the viewer leaves stamped with when it was sent, so the shared Mac can judge it")
  func stamped() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    async let run: Link?? = try? session.run(viewer, name: "work")
    let before = HostTime.now()
    session.send(.key(try #require(Key(code: 1, down: true, modifiers: []))))
    var sent: UInt64?
    while sent == nil {
      let message = try await host.input.receive()
      sent = message.sent
    }
    #expect(try #require(sent) >= before)
    #expect(try #require(sent) <= HostTime.now())
    close()
    _ = await run
  }

  @Test("a second without a clock reply pauses the picture as silent, and the next reply brings it back")
  func silence() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Mutex<[ViewerState]>([])
    let clock = ManualClock()
    let session = try makeSession(clock: clock) { state in reports.withLock { $0.append(state) } }
    async let run: Link?? = try? session.run(viewer, name: "work")
    let silent = { () -> Bool? in
      guard case .connected(let watching) = reports.withLock({ $0.last }) else {
        return nil
      }
      return watching.silent
    }
    await eventually { silent() == false }
    // All three of the session's loops asleep before each step (probes, stats, silence), so none misses one.
    for _ in 0..<6 {
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(250))
    }
    await eventually { silent() == true }
    try await host.control.send(.clockReply(ClockReply(id: 1, sent: 1, received: 2, replied: 2)))
    await eventually { silent() == false }
    #expect(silent() == false)
    close()
    _ = await run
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
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .milliseconds(250))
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
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .milliseconds(250))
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
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .milliseconds(250))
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
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(250))
    }
    let next = try await run.get()
    #expect(next?.peer == standbyKey)
    close()
    closeStandby()
  }

  @Test("a standby that connects after the link answered again is let go, and the session goes on on its link")
  func standbyLetGo() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (standby, _, closeStandby) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let clock = ManualClock()
    let dialled = Mutex<CheckedContinuation<Void, Never>?>(nil)
    let session = try makeSession(clock: clock) { _ in }
    async let run = Result { () async throws(LinkError) in
      try await session.run(viewer, name: "work") { _ async throws(LinkError) in
        await withCheckedContinuation { continuation in dialled.withLock { $0 = continuation } }
        return standby
      }
    }
    for _ in 0..<3 {
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(250))
    }
    await eventually { dialled.withLock { $0 != nil } }
    try await host.control.send(.clockReply(ClockReply(id: 1, sent: 1, received: 2, replied: 2)))
    await eventually { clock.sleeping == 3 }
    clock.advance(by: .milliseconds(250))
    await eventually { clock.sleeping == 3 }
    dialled.withLock { $0?.resume() }
    await eventually { clock.sleeping == 3 }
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

  @Test("a session hands its silent link over, closing it from here rather than keeping it, and returns the standby")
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
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(250))
    }
    guard case .handedOver(let next, _) = await connect else {
      Issue.record("not handed over")
      return
    }
    #expect(next.peer == standbyKey)
    #expect(quieted.withLock { $0 } == 0)
    close()
    closeStandby()
  }

  @Test("cancelled once in, the session ends as closed here and lets its link go rather than keeping it")
  func cancelledOnceIn() async throws {
    let quieted = Mutex(0)
    let (viewer, host, close) = Link.memoryPair(
      viewer: viewerKey,
      host: hostKey,
      quiet: { quieted.withLock { $0 += 1 } }
    )
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work", key: hostKey, mayConnectHere: false))
    let isIn = Mutex(false)
    let session = try makeSession(
      store: store,
      dial: { _, _, _, _, _ in viewer },
      report: { state in
        if case .connected = state {
          isIn.withLock { $0 = true }
        }
      }
    )
    let visit = Task { await session.connect(to: "work", called: "work", expecting: hostKey) { _ in true } }
    try await host.welcome(as: "work")
    await eventually { isIn.withLock { $0 } }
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
    let session = try makeSession { _ in }
    #expect(session.tally == nil)
    async let run: Link?? = try? session.run(viewer, name: "work")
    await eventually { session.tally === viewer.tally }
    close()
    _ = await run
    #expect(session.tally === viewer.tally)
  }

  @Test("the routes the shared Mac tells are kept with it, each telling in place of the last")
  func keepsRoutes() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let store = PairedMacsStore(keeping: .unsaved(), seal: seal)
    try await store.remember(PairedMac(name: "work", address: "work.local", key: hostKey, mayConnectHere: false))
    let session = try makeSession(store: store) { _ in }
    async let run: Link?? = try? session.run(viewer, name: "work")
    let route = try #require(TailnetRoute(.name, bytes: Array("work.example.ts.net".utf8)))
    try await host.control.send(.routes(Routes(firstOf: [route])))
    await eventually { await store.mac(with: hostKey)?.routes == [route] }
    try await host.control.send(.routes(Routes(firstOf: [])))
    await eventually { await store.mac(with: hostKey)?.routes == [] }
    #expect(await store.mac(with: hostKey)?.address == "work.local")
    close()
    _ = await run
  }

  @Test("the Mac's pointer shape and an action refused there are told on their own, never reporting the session")
  func toldApart() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Recorder<ViewerState>()
    let shapes = Recorder<PointerShape>()
    let refusals = Recorder<SystemAction>()
    let session = try makeSession(
      pointerShape: { shapes.record($0) },
      refused: { refusals.record($0) },
      report: { reports.record($0) }
    )
    async let run: Link?? = try? session.run(viewer, name: "work")
    let display = DisplayInfo(id: 1, name: "", pixelWidth: 3456, pixelHeight: 2234, pointWidth: 1728, pointHeight: 1117)
    try await host.control.send(.displays(Displays(firstOf: [display])))
    await eventually {
      guard case .connected(let watching) = reports.last else {
        return false
      }
      return watching.display == display
    }
    let before = reports.all.count
    try await host.control.send(.pointerShape(.iBeam))
    try await host.control.send(.actionOff(ActionOff(.notificationCenter)))
    try await host.control.send(.pointerShape(.arrow))
    await eventually { shapes.all.count == 2 }
    #expect(shapes.all == [.iBeam, .arrow])
    #expect(refusals.all == [.notificationCenter])
    #expect(reports.all.count == before)
    close()
    _ = await run
  }

  @Test("a session given no cap sends none")
  func noCap() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    let viewport = Viewport(display: 1, width: 1180, height: 820)
    session.resize(viewport)
    async let run: Link?? = try? session.run(viewer, name: "work")
    #expect(try await told(on: host) == .viewport(viewport))
    close()
    _ = await run
  }

  @Test("a capped session tells the Mac its cap before its first viewport")
  func capFirst() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    let viewport = Viewport(display: 1, width: 1180, height: 820)
    session.resize(viewport)
    session.cap(.thirty)
    async let run: Link?? = try? session.run(viewer, name: "work")
    #expect(try await told(on: host) == .frameCap(.thirty))
    #expect(try await told(on: host) == .viewport(viewport))
    close()
    _ = await run
  }

  @Test("focus wanted is told before the first viewport, and the Mac's focus reaches the slot as it comes")
  func focusWanted() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let focuses = Recorder<Focus>()
    let session = try makeSession(focus: { focuses.record($0) }, report: { _ in })
    let viewport = Viewport(display: 1, width: 1180, height: 820)
    session.resize(viewport)
    session.wantFocus(true)
    async let run: Link?? = try? session.run(viewer, name: "work")
    #expect(try await told(on: host) == .focusWanted(FocusWanted(true)))
    #expect(try await told(on: host) == .viewport(viewport))
    let focus = Focus(window: nil, caret: nil, field: .text, turn: 1)
    try await host.control.send(.focus(focus))
    await eventually { focuses.all == [focus] }
    close()
    _ = await run
  }

  @Test("a cap changed during a session reaches the Mac at once, the same one again not at all, and 60 as any other")
  func capChanged() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let session = try makeSession { _ in }
    async let run: Link?? = try? session.run(viewer, name: "work")
    session.cap(.fifteen)
    #expect(try await told(on: host) == .frameCap(.fifteen))
    session.cap(.fifteen)
    let viewport = Viewport(display: 1, width: 1180, height: 820)
    session.resize(viewport)
    #expect(try await told(on: host) == .viewport(viewport))
    session.cap(.sixty)
    #expect(try await told(on: host) == .frameCap(.sixty))
    close()
    _ = await run
  }

  @Test("a shorter quiet time given during a session lets the screen sleep sooner")
  func quietTime() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Recorder<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock, awake: .screen(quietAfter: .seconds(300))) { reports.record($0) }
    async let run: Link?? = try? session.run(viewer, name: "work")
    try await host.video.send(try frame(1, bytes: 2_000, key: true))
    try await keyFrameAsked(on: host)
    await second(on: clock)
    await eventually { Self.screenAwake(reports) == true }
    session.sleepScreen(after: .seconds(2))
    await second(on: clock)
    #expect(Self.screenAwake(reports) == true)
    await second(on: clock)
    await eventually { Self.screenAwake(reports) == false }
    close()
    _ = await run
  }

  @Test("a frame as small as a caret's blink doesn't keep the screen lit, and the frame of a typed letter does")
  func smallChange() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let reports = Recorder<ViewerState>()
    let clock = ManualClock()
    let session = try makeSession(clock: clock, awake: .screen(quietAfter: .seconds(300))) { reports.record($0) }
    async let run: Link?? = try? session.run(viewer, name: "work")
    try await host.video.send(try frame(1, bytes: 300, key: false))
    try await keyFrameAsked(on: host)
    await second(on: clock)
    #expect(Self.screenAwake(reports) == false)
    try await host.video.send(try frame(2, bytes: 2_500, key: true))
    try await keyFrameAsked(on: host)
    await second(on: clock)
    await eventually { Self.screenAwake(reports) == true }
    close()
    _ = await run
  }

  // The next thing the session tells the Mac on the control lane that isn't a clock probe, within a hundred thousand
  // turns of other tasks: one that never comes fails the test then rather than holding it.
  private func told(on host: Link) async throws -> ControlMessage {
    let message = try await withThrowingTaskGroup(of: ControlMessage?.self) { group in
      group.addTask {
        while true {
          let message = try await host.control.receive()
          if case .clockProbe = message {
            continue
          }
          return message
        }
      }
      group.addTask {
        await settle(turns: 100_000)
        return nil
      }
      defer { group.cancelAll() }
      return try await group.next() ?? nil
    }
    return try #require(message, "the session told the Mac nothing more")
  }

  // A frame of `bytes` that doesn't decode, so the session asks for a key frame once it has taken it in.
  private func frame(_ id: UInt32, bytes: Int, key: Bool) throws -> Frame {
    try #require(
      Frame(
        id: id,
        generation: 1,
        flags: key ? .keyFrame : [],
        qp: 30,
        capturedAt: 1,
        encodedAt: 2,
        parameterSets: [],
        units: Data(count: bytes)
      )
    )
  }

  // Waits until the session asked for a key frame: by then it has taken in the frame that didn't decode.
  private func keyFrameAsked(on host: Link) async throws {
    while true {
      if case .keyFrameRequest = try await host.control.receive() {
        return
      }
    }
  }

  // A second on the session's clock, a quarter at a time, each once its three loops sleep (probes, stats, silence).
  private func second(on clock: ManualClock) async {
    for _ in 0..<4 {
      await eventually { clock.sleeping == 3 }
      clock.advance(by: .milliseconds(250))
    }
    await eventually { clock.sleeping == 3 }
  }

  // Whether the session last said the screen should stay lit; nil before it is connected.
  private static func screenAwake(_ reports: Recorder<ViewerState>) -> Bool? {
    guard case .connected(let watching) = reports.last else {
      return nil
    }
    return watching.screenAwake
  }

  private func makeSession(
    clock: ManualClock = ManualClock(),
    store: PairedMacsStore? = nil,
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ in throw .closed },
    pointerShape: (@Sendable (PointerShape) -> Void)? = nil,
    focus: (@Sendable (Focus) -> Void)? = nil,
    refused: @escaping @Sendable (SystemAction) -> Void = { _ in },
    awake: AwakeRule = .activities,
    report: @escaping @Sendable (ViewerState) -> Void
  ) throws -> ViewerSession {
    let identity = Identity.sample("Home")
    return ViewerSession(
      identity: identity,
      name: "Home",
      store: store ?? PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: clock,
      copied: { _ in },
      pointerShape: pointerShape,
      focus: focus,
      refused: refused,
      awake: awake,
      report: report,
      dial: dial
    )
  }
}
