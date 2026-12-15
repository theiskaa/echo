#if DEBUG
  import EchoTestSupport
  import EchoWire
  import Foundation
  import Testing

  @testable import EchoLink

  /// What a link held by a fault, or reporting another interface, keeps of the link it was made from.
  struct LinkDecoratorTests {
    // The other ends of a link's lanes and datagrams, which a test sends from.
    private struct Ends {
      let control: LaneStream<ControlMessage>
      let input: LaneStream<InputMessage>
      let video: LaneStream<Frame>
      let datagrams: Datagrams
    }

    private static let health = LinkHealth(smoothed: .milliseconds(20), least: .milliseconds(10), variance: .zero)
    private let viewerKey = KeyHash.sample("viewer")
    private let hostKey = KeyHash.sample("host")

    // A link over lanes and datagrams in memory, made with known parts, dialled at "work.local", whose side streams
    // arrive back on it, and the other ends of its lanes and datagrams, with what it was told of being let in and
    // quieted.
    private func made(keptBy kept: KeptParts, calls: Recorder<String>) -> (link: Link, ends: Ends, ending: Ending) {
      let (control, otherControl, _) = LaneStream<ControlMessage>.memoryPair()
      let (input, otherInput, _) = LaneStream<InputMessage>.memoryPair()
      let (video, otherVideo, _) = LaneStream<Frame>.memoryPair()
      let datagrams = Datagrams.memoryPair()
      let arrivals = SideArrivals(keptBy: kept) { _ in }
      let ending = Ending()
      var link = Link(
        local: viewerKey,
        peer: hostKey,
        control: control,
        input: input,
        video: video,
        datagrams: datagrams.first,
        ending: ending,
        opening: { _ throws(LinkError) in
          let (opened, arrived, _) = SideStream<FileMessage>.memoryPair()
          guard arrivals.offer(arrived) else {
            await arrived.end()
            throw .closed
          }
          return opened
        },
        arrivals: arrivals,
        kept: kept,
        cleared: { calls.record("cleared") },
        quiet: { calls.record("quiet") },
        health: { Self.health },
        tally: LinkTally(),
        interface: .wired
      )
      link.dialledAt = "work.local"
      let ends = Ends(control: otherControl, input: otherInput, video: otherVideo, datagrams: datagrams.second)
      return (link, ends, ending)
    }

    // Whether `decorated` keeps every part of `link`, its lanes, datagrams and side streams still carrying, and says
    // it was dialled nowhere.
    private func expectSameParts(_ decorated: Link, as link: Link, ends: Ends) async throws {
      #expect(decorated.local == link.local)
      #expect(decorated.peer == link.peer)
      #expect(decorated.tally === link.tally)
      #expect(await decorated.health() == Self.health)
      #expect(decorated.dialledAt == nil)
      try await ends.control.send(.clockProbe(ClockProbe(id: 1, sent: 0)))
      #expect(try await decorated.control.receive() == .clockProbe(ClockProbe(id: 1, sent: 0)))
      let input = InputMessage.frameAck(FrameAck(id: 1, received: 2))
      try await ends.input.send(input)
      #expect(try await decorated.input.receive() == input)
      try await ends.video.send(Frame.picture())
      #expect(try await decorated.video.receive() == Frame.picture())
      #expect(await decorated.datagrams.open())
      try await ends.datagrams.send(Data([1, 2, 3]))
      #expect(try await decorated.datagrams.receive() == Data([1, 2, 3]))
      var arriving = decorated.fileStreams()
        .makeAsyncIterator()
      let opened = try await decorated.openFileStream()
      try await opened.send(.accept)
      let arrived = try #require(await arriving.next())
      #expect(try await arrived.next() == .accept)
      await opened.end()
      await arrived.end()
    }

    // Whether `decorated` is let in, let go and ended as the link it came from is.
    private func expectSameEnd(_ decorated: Link, kept: KeptParts, calls: Recorder<String>, ending: Ending) {
      decorated.cleared()
      #expect(decorated.letGo(endedHere: false))
      #expect(kept.count == 1)
      #expect(calls.all == ["cleared", "quiet"])
      ending.finish()
      #expect(decorated.hasEnded)
    }

    @Test("a link reporting another interface keeps every part of the link it came from, but where it was dialled")
    func reporting() async throws {
      let kept = KeptParts(most: .max, forGood: true)
      let calls = Recorder<String>()
      let (link, ends, ending) = made(keptBy: kept, calls: calls)
      let reported = link.reporting(.cellular)
      #expect(reported.interface == .cellular)
      try await expectSameParts(reported, as: link, ends: ends)
      expectSameEnd(reported, kept: kept, calls: calls, ending: ending)
    }

    @Test("a held link keeps every part of the link it came from, but where it was dialled")
    func held() async throws {
      let kept = KeptParts(most: .max, forGood: true)
      let calls = Recorder<String>()
      let (link, ends, ending) = made(keptBy: kept, calls: calls)
      let held = link.held(by: LinkFault())
      #expect(held.interface == .wired)
      try await expectSameParts(held, as: link, ends: ends)
      expectSameEnd(held, kept: kept, calls: calls, ending: ending)
    }

    @Test("a held link reporting another interface keeps every part of the link it came from, but where it was dialled")
    func heldReporting() async throws {
      let kept = KeptParts(most: .max, forGood: true)
      let calls = Recorder<String>()
      let (link, ends, ending) = made(keptBy: kept, calls: calls)
      let both = link.held(by: LinkFault())
        .reporting(.wifi)
      #expect(both.interface == .wifi)
      try await expectSameParts(both, as: link, ends: ends)
      expectSameEnd(both, kept: kept, calls: calls, ending: ending)
    }
  }
#endif
