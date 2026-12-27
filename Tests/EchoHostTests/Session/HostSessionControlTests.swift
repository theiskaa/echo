import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionControlTests {
  private let keys = SessionFixture.keys

  @Test("a clock probe is answered with its id and send time, and times from this Mac's clock")
  func clockReply() async throws {
    let screen = FakeScreen()
    try await SessionFixture.visit(screen: screen) { viewer in
      try await viewer.control.send(.clockProbe(ClockProbe(id: 7, sent: 42)))
      var reply: ClockReply?
      while reply == nil {
        if case .clockReply(let answer) = try await viewer.control.receive() {
          reply = answer
        }
      }
      #expect(reply?.id == 7)
      #expect(reply?.sent == 42)
    }
  }

  @Test("a control message of a kind a later viewer added is dropped, and the session reads on")
  func laterKindDropped() async throws {
    let (viewer, host, close, _, toHost) = Link.rawPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    // Kind 200, with three bytes of body.
    try toHost(Data([3, 0, 0, 0, 200, 1, 2, 3]))
    async let session: Void = SessionFixture.run(host, screen: screen)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    close()
    _ = await session
  }

  @Test("a file the session has nowhere to land is refused, and the session goes on")
  func fileStreamEnded() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    async let session: Void = SessionFixture.run(host, screen: screen)
    // Answered once the session runs, so the stream comes to the session, not before it.
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    let stream = try await viewer.openFileStream()
    let offer = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 5, name: "notes.txt"))
    try? await stream.send(.offer(offer))
    #expect(try await stream.next() == .refuse(.cantUseFolder))
    #expect(try await stream.next() == nil)
    await stream.end()
    #expect(try await SessionFixture.answered(probe: 8, on: viewer))
    close()
    _ = await session
  }

  @Test("a viewer that sends what only the shared Mac may ends its session, and the picture stops")
  func wrongSender() async throws {
    let (viewer, host, _) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    try await viewer.control.send(.notice(.locked))
    await #expect(throws: LinkError.garbled) {
      try await HostSession.run(host, capturing: screen.capturing, posting: FakeHands().posting)
    }
    #expect(screen.finished.withLock { $0 })
  }

  @Test("this Mac probes the viewer every 50 ms, and every fifth round trip reaches the picture's pacing")
  func probes() async throws {
    let screen = FakeScreen()
    let clock = ManualClock()
    try await SessionFixture.visit(screen: screen, on: clock) { viewer in
      var heard: [Int] = []
      var sent: ClockProbe?
      for _ in 0..<5 {
        // The probes and the Accessibility check wait on the clock, the probes again once each has gone.
        await eventually { clock.sleeping == 2 }
        clock.advance(by: .milliseconds(50))
        var probe: ClockProbe?
        while probe == nil {
          if case .clockProbe(let sent) = try await viewer.control.receive() {
            probe = sent
          }
        }
        let replied = try #require(probe)
        try await viewer.control.send(
          .clockReply(ClockReply(id: replied.id, sent: replied.sent, received: 7, replied: 7))
        )
        // The control lane is read in order, so a probe of the viewer's answered means the reply before it was read.
        _ = try await SessionFixture.answered(probe: replied.id, on: viewer)
        heard.append(screen.probes.withLock { $0.count })
        sent = replied
      }
      #expect(heard == [0, 0, 0, 0, 1])
      let last = try #require(sent)
      #expect(try #require(screen.probes.withLock { $0.first }) <= HostTime.now() - last.sent)
    }
  }

  @Test("a resting Mac answers every probe of the viewer and sends none of its own, until a beat of 50 comes")
  func rests() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let clock = ManualClock()
    async let session: Void = SessionFixture.run(host, on: clock)
    // What this Mac sent of its own until it answered the viewer's probe `id`, which says the messages before it were
    // read.
    func probesUntilAnswered(_ id: UInt32) async throws -> Int {
      try await viewer.control.send(.clockProbe(ClockProbe(id: id, sent: 42)))
      var probes = 0
      while true {
        switch try await viewer.control.receive() {
        case .clockProbe:
          probes += 1
        case .clockReply(let reply) where reply.id == id:
          return probes
        default:
          break
        }
      }
    }
    // A tick of the probes' clock, once they and the Accessibility check wait on it.
    func tick() async {
      await eventually { clock.sleeping == 2 }
      clock.advance(by: ProbeBeat.interval)
      await eventually { clock.sleeping == 2 }
    }
    try await viewer.control.send(.beat(try #require(Beat(every: 1_000))))
    #expect(try await probesUntilAnswered(1) == 0)
    for _ in 0..<3 {
      await tick()
    }
    #expect(try await probesUntilAnswered(2) == 0)
    try await viewer.control.send(.beat(try #require(Beat(every: Beat.fastest))))
    #expect(try await probesUntilAnswered(3) == 0)
    await tick()
    #expect(try await probesUntilAnswered(4) == 1)
    close()
    _ = await session
  }

  @Test("a session that can control tells its service so as it starts, in case the one before said it couldn't")
  func tellsControl() async throws {
    let (_, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let told = Told<Notice>()
    async let session: Void? = try? HostSession.run(host, posting: FakeHands().posting, told: { told.record($0) })
    await told.until { !told.all.isEmpty }
    #expect(told.all == [.controlBack])
    close()
    _ = await session
  }

  @Test("a session tells its service each notice it sends, once sent")
  func tellsService() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let screen = FakeScreen()
    let told = Mutex<[Notice]>([])
    async let session: Void? = try? HostSession.run(
      host,
      capturing: screen.capturing,
      posting: FakeHands(allowed: false).posting,
      told: { notice in told.withLock { $0.append(notice) } }
    )
    screen.stop(with: .screenRecordingOff)
    var sent: Set<Notice> = []
    while sent.count < 2 {
      if case .notice(let notice) = try await viewer.control.receive() {
        sent.insert(notice)
      }
    }
    await eventually { told.withLock { $0.count } == 2 }
    #expect(sent == [.screenRecordingOff, .accessibilityOff])
    #expect(Set(told.withLock { $0 }) == sent)
    close()
    _ = await session
  }
}
