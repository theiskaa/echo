#if DEBUG
  import EchoTestSupport
  import Testing

  @testable import EchoHost
  @testable import EchoLink

  extension HostServiceDoorTests {
    @Test(
      "over loopback, a paired Mac gets in while its address has no place left, and once taken back it doesn't",
      .enabled(if: Loopback.isAsked),
      .timeLimit(.minutes(1))
    )
    func pairedThroughFullDoor() async throws {
      let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
      let home = Identity.sample("home")
      let stranger = Identity.sample("stranger")
      try await store.remember(PairedMac(name: "Home", address: nil, key: home.keyHash, mayConnectHere: true))
      let port = UInt16.random(in: 40_000...60_000)
      // No place for any address, and a clock nobody moves, so no place comes back.
      let service = Self.service(on: store) { paired, session throws(LinkError) in
        try await LinkListener(
          identity: Identity.sample("work"),
          advert: nil,
          port: port,
          paired: paired,
          pace: DoorPace(room: 0),
          kept: EndedConnections.kept,
          clock: ManualClock()
        )
        .run(session)
      }
      let running = Task { try await service.run() }
      defer { running.cancel() }
      #expect(try await Self.enter(as: home, port: port) == "work")
      await #expect(throws: LinkError.self) {
        try await Self.enter(as: stranger, port: port)
      }
      try await store.stopAllowing(home.keyHash)
      await #expect(throws: LinkError.self) {
        try await Self.enter(as: home, port: port)
      }
    }

    // A viewer's dial and its side of getting in, as a Mac that knows this one; the first dial waits for the listener.
    private static func enter(as viewer: Identity, port: UInt16) async throws -> String {
      let link = try await LinkDialer.dial(
        "127.0.0.1",
        port: port,
        name: "work",
        identity: viewer,
        expecting: nil,
        within: .seconds(10)
      )
      return try await Admission.enter(link, calling: "work", as: "Home", knowsMac: true, pause: ManualClock.never) {
        _ in
        true
      }
    }
  }
#endif
