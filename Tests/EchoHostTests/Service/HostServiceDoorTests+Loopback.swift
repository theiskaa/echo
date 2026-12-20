#if DEBUG
  import EchoTestClock
  import EchoTestSupport
  import Testing

  @testable import EchoHost
  @testable import EchoLink

  extension HostServiceDoorTests {
    @Test(
      "over loopback, a paired Mac gets in while its address has no place left, and once another copy of Echo takes it back it is asked about",
      .enabled(if: Loopback.isAsked),
      .timeLimit(.minutes(1))
    )
    func pairedThroughFullDoor() async throws {
      let keeping = ListKeeping.unsaved()
      let seal = TestSeal.make()
      let store = PairedMacsStore(keeping: keeping, seal: seal)
      let elsewhere = PairedMacsStore(keeping: keeping, seal: seal)
      let home = Identity.sample("home")
      let stranger = Identity.sample("stranger")
      try await store.remember(PairedMac(name: "Home", address: nil, key: home.keyHash, mayConnectHere: true))
      let port = UInt16.random(in: 40_000...60_000)
      let states = Recorder<HostState>()
      // No place for any address, and a clock nobody moves, so no place comes back.
      let listen: HostService.Listen = { paired, session, opened throws(LinkError) in
        try await LinkListener(
          identity: Identity.sample("work"),
          advert: nil,
          port: port,
          paired: paired,
          pace: DoorPace(room: 0),
          kept: EndedConnections.kept,
          clock: ManualClock()
        )
        .run(session, opened: opened)
      }
      let service = Self.service(on: store, report: { states.record($0) }, listen: listen)
      let running = Task { try await service.run() }
      defer { running.cancel() }
      #expect(try await Self.enter(as: home, port: port) == "work")
      await #expect(throws: LinkError.refused("work")) {
        try await Self.enter(as: stranger, port: port, knowsMac: false)
      }
      // Taken back where this copy of Echo hasn't read it: its door still lets the Mac past, and letting it in reads
      // the list whole.
      try await elsewhere.stopAllowing(home.keyHash)
      #expect(store.allowedHere.contains(home.keyHash))
      let entering = Task { try await Self.enter(as: home, port: port) }
      defer { entering.cancel() }
      await eventually(turns: 50_000_000) { states.last?.request != nil }
      #expect(!store.allowedHere.contains(home.keyHash))
      #expect(states.all.allSatisfy { $0.viewer == nil || $0.request == nil })
    }

    @Test(
      "over loopback, sharing started while a copy of Echo quitting still holds the port listens once that copy lets go",
      .enabled(if: Loopback.isAsked),
      .timeLimit(.minutes(1))
    )
    func listensOncePortLetGo() async throws {
      let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
      let home = Identity.sample("home")
      try await store.remember(PairedMac(name: "Home", address: nil, key: home.keyHash, mayConnectHere: true))
      let port = UInt16.random(in: 40_000...60_000)
      let listener: @Sendable (@escaping @Sendable (KeyHash) async -> Bool) -> LinkListener = { paired in
        LinkListener(
          identity: Identity.sample("work"),
          advert: nil,
          port: port,
          paired: paired,
          pace: DoorPace(),
          kept: EndedConnections.kept,
          clock: ContinuousClock()
        )
      }
      // Dialled, so the copy quitting is known to hold the port as sharing starts.
      let quitting = Task {
        try await listener { _ in true }
          .run { _ in }
      }
      _ = try await LinkDialer.dial(
        "127.0.0.1",
        port: port,
        name: "work",
        identity: home,
        expecting: nil,
        within: .seconds(10)
      )
      let (tries, tried) = AsyncStream.makeStream(of: Void.self)
      let service = Self.service(on: store, clock: ContinuousClock()) { paired, session, opened throws(LinkError) in
        tried.yield()
        try await listener(paired)
          .run(session, opened: opened)
      }
      let running = Task { try await service.run() }
      defer { running.cancel() }
      // A second try means the first found the port held.
      var each = tries.makeAsyncIterator()
      await each.next()
      await each.next()
      quitting.cancel()
      _ = await quitting.result
      #expect(try await Self.enter(as: home, port: port) == "work")
    }

    // A viewer's dial and its side of getting in, as a Mac that knows this one unless said; the first dial waits for
    // the listener.
    private static func enter(as viewer: Identity, port: UInt16, knowsMac: Bool = true) async throws -> String {
      let link = try await LinkDialer.dial(
        "127.0.0.1",
        port: port,
        name: "work",
        identity: viewer,
        expecting: nil,
        within: .seconds(10)
      )
      return try await Admission.enter(
        link,
        calling: "work",
        as: "Home",
        device: .mac,
        knowsMac: knowsMac,
        pause: ManualClock.never
      ) { _ in true }
    }
  }
#endif
