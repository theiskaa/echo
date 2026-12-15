#if DEBUG
  import EchoTestSupport
  import EchoWire
  import Testing

  @testable import EchoLink

  /// What a link held by a fault, or reporting another interface, keeps of the link it was made from.
  struct LinkDecoratorTests {
    private static let health = LinkHealth(smoothed: .milliseconds(20), least: .milliseconds(10), variance: .zero)
    private let viewerKey = KeyHash.sample("viewer")
    private let hostKey = KeyHash.sample("host")

    // A link over lanes in memory, made with known parts, dialled at "work.local", and the other ends of its control
    // lane, with what it was told of being let in and quieted.
    private func made(
      keptBy kept: KeptParts,
      calls: Recorder<String>
    ) -> (link: Link, host: LaneStream<ControlMessage>, ending: Ending) {
      let (control, host, _) = LaneStream<ControlMessage>.memoryPair()
      let (input, _, _) = LaneStream<InputMessage>.memoryPair()
      let (video, _, _) = LaneStream<Frame>.memoryPair()
      let ending = Ending()
      var link = Link(
        local: viewerKey,
        peer: hostKey,
        control: control,
        input: input,
        video: video,
        ending: ending,
        kept: kept,
        cleared: { calls.record("cleared") },
        quiet: { calls.record("quiet") },
        health: { Self.health },
        tally: LinkTally(),
        interface: .wired
      )
      link.dialledAt = "work.local"
      return (link, host, ending)
    }

    // Whether `decorated` keeps every part of `link`, its lanes still carrying, and says it was dialled nowhere.
    private func expectSameParts(_ decorated: Link, as link: Link, host: LaneStream<ControlMessage>) async throws {
      #expect(decorated.local == link.local)
      #expect(decorated.peer == link.peer)
      #expect(decorated.tally === link.tally)
      #expect(await decorated.health() == Self.health)
      #expect(decorated.dialledAt == nil)
      try await host.send(.clockProbe(ClockProbe(id: 1, sent: 0)))
      #expect(try await decorated.control.receive() == .clockProbe(ClockProbe(id: 1, sent: 0)))
    }

    @Test("a link reporting another interface keeps every part of the link it came from, but where it was dialled")
    func reporting() async throws {
      let kept = KeptParts(most: .max, forGood: true)
      let calls = Recorder<String>()
      let (link, host, ending) = made(keptBy: kept, calls: calls)
      let reported = link.reporting(.cellular)
      #expect(reported.interface == .cellular)
      try await expectSameParts(reported, as: link, host: host)
      reported.cleared()
      #expect(reported.letGo(endedHere: false))
      #expect(kept.count == 1)
      #expect(calls.all == ["cleared", "quiet"])
      ending.finish()
      #expect(reported.hasEnded)
    }

    @Test("a held link keeps every part of the link it came from, but where it was dialled, and so does one reporting")
    func held() async throws {
      let kept = KeptParts(most: .max, forGood: true)
      let calls = Recorder<String>()
      let (link, host, ending) = made(keptBy: kept, calls: calls)
      let held = link.held(by: LinkFault())
      #expect(held.interface == .wired)
      try await expectSameParts(held, as: link, host: host)
      let both = held.reporting(.wifi)
      #expect(both.interface == .wifi)
      try await expectSameParts(both, as: link, host: host)
      both.cleared()
      #expect(both.letGo(endedHere: false))
      #expect(kept.count == 1)
      #expect(calls.all == ["cleared", "quiet"])
      ending.finish()
      #expect(both.hasEnded)
    }
  }
#endif
