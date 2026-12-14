import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionSoundTests {
  private let keys = SessionFixture.keys

  private static func want(_ request: UInt32, _ profile: SoundProfile?, on viewer: Link) async throws {
    try await viewer.control.send(.soundWanted(try #require(SoundWanted(request: request, profile: profile))))
  }

  private static func answer(on viewer: Link) async throws -> SoundState {
    try await SessionFixture.next(on: viewer) { message in
      guard case .sound(let state) = message else {
        return nil
      }
      return state
    }
  }

  @Test("a viewer that may hear an unlocked Mac is set up, and sound is captured and sent only from its ready on")
  func listening() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.want(1, .local, on: viewer)
    let setup = try #require(SoundSetup(epoch: 1, profile: .local, cookie: FakeSound.cookie))
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .configured(setup)))
    #expect(sound.counts.withLock { $0.started } == 0)
    #expect(await viewer.datagrams.open())
    try await viewer.control.send(.soundReady(try #require(SoundReady(request: 1, epoch: 1))))
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    sound.play(.sound([0xFC, 1], at: 500))
    let played = try SoundPacket(datagram: try await viewer.datagrams.receive())
    sound.play(.quiet(at: 10_500))
    let quiet = try SoundPacket(datagram: try await viewer.datagrams.receive())
    #expect(played == SoundPacket(epoch: 1, run: 1, sequence: 0, firstSample: 500, opus: Data([0xFC, 1])))
    #expect(quiet == SoundPacket(epoch: 1, run: 1, sequence: 1, firstSample: 10_500, opus: Data()))
    #expect(sound.counts.withLock { $0.started } == 1)
    close()
    _ = await session
  }

  @Test("while the screen is locked, or for a viewer the person here doesn't let hear, nothing is made")
  func closed() async throws {
    for (locked, mayHear) in [(true, true), (false, false)] {
      let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
      let (hands, sound) = (FakeHands(), FakeSound())
      hands.lock(locked)
      async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, mayHear: mayHear)
      try await Self.want(1, .tailnet, on: viewer)
      #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .denied))
      #expect(sound.counts.withLock { $0.prepared } == 0)
      close()
      _ = await session
    }
  }

  @Test("an ask before the lock is read waits for it, and is answered once it is")
  func waitsForLock() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.want(1, .tailnet, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    #expect(sound.counts.withLock { $0.prepared } == 0)
    hands.lock(true)
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .denied))
    close()
    _ = await session
  }

  @Test("the lock stops the capture before saying so, and what it still hands on, or a ready again, goes nowhere")
  func lockStops() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.want(1, .local, on: viewer)
    _ = try await Self.answer(on: viewer)
    #expect(await viewer.datagrams.open())
    let ready = ControlMessage.soundReady(try #require(SoundReady(request: 1, epoch: 1)))
    try await viewer.control.send(ready)
    _ = try await Self.answer(on: viewer)
    hands.lock(true)
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    sound.play(.sound([0xFC], at: 1))
    try await viewer.control.send(ready)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    #expect(sound.counts.withLock { $0.started } == 1)
    hands.lock(false)
    try await Self.want(2, .local, on: viewer)
    _ = try await Self.answer(on: viewer)
    try await viewer.control.send(.soundReady(try #require(SoundReady(request: 2, epoch: 2))))
    _ = try await Self.answer(on: viewer)
    sound.play(.sound([0xFD], at: 2))
    // Datagrams arrive in order here: had the one after the lock gone, it would be read first.
    let first = try SoundPacket(datagram: try await viewer.datagrams.receive())
    #expect(first == SoundPacket(epoch: 2, run: 1, sequence: 0, firstSample: 2, opus: Data([0xFD])))
    close()
    _ = await session
  }

  @Test("a newer ask stops what an older one set up, and a ready for the older starts nothing")
  func newerAsk() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.want(1, .local, on: viewer)
    _ = try await Self.answer(on: viewer)
    try await Self.want(2, nil, on: viewer)
    #expect(try await Self.answer(on: viewer) == SoundState(request: 2, answer: .off))
    try await viewer.control.send(.soundReady(try #require(SoundReady(request: 1, epoch: 1))))
    try await Self.want(1, .local, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 0, stopped: 1))
    close()
    _ = await session
  }

  @Test("a session whose viewer never asks makes, captures and sends nothing for sound")
  func silentByDefault() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    hands.lock(true)
    hands.lock(false)
    #expect(try await SessionFixture.answered(probe: 8, on: viewer))
    #expect(sound.counts.withLock { $0 } == (prepared: 0, started: 0, stopped: 0))
    close()
    _ = await session
  }

  @Test("a capture that doesn't start leaves sound unavailable, and nothing running")
  func failedStart() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    sound.starts.withLock { $0 = false }
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.want(1, .local, on: viewer)
    _ = try await Self.answer(on: viewer)
    try await viewer.control.send(.soundReady(try #require(SoundReady(request: 1, epoch: 1))))
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .unavailable))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    close()
    _ = await session
  }

  // Asks and readies, answered configured then listening.
  private static func listen(_ request: UInt32, epoch: UInt32, on viewer: Link) async throws {
    try await want(request, .local, on: viewer)
    _ = try await answer(on: viewer)
    #expect(await viewer.datagrams.open())
    try await viewer.control.send(.soundReady(try #require(SoundReady(request: request, epoch: epoch))))
  }

  @Test("a lock that comes while the capture starts stops it before a packet goes")
  func lockWhileStarting() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    let (held, release) = AsyncStream<Void>.makeStream()
    let (entered, enter) = AsyncStream<Void>.makeStream()
    sound.starting.withLock {
      $0 = {
        enter.yield()
        for await _ in held {
          break
        }
      }
    }
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.listen(1, epoch: 1, on: viewer)
    for await _ in entered {
      break
    }
    hands.lock(true)
    _ = try await SessionFixture.next(on: viewer) { $0 == .notice(.locked) ? true : nil }
    release.yield()
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 1, stopped: 1))
    sound.play(.sound([0xFC], at: 1))
    sound.starting.withLock { $0 = nil }
    hands.lock(false)
    try await Self.listen(2, epoch: 2, on: viewer)
    #expect(try await Self.answer(on: viewer) == SoundState(request: 2, answer: .listening))
    sound.play(.sound([0xFD], at: 2))
    let first = try SoundPacket(datagram: try await viewer.datagrams.receive())
    #expect(first.epoch == 2)
    close()
    _ = await session
  }

  @Test("a capture that stops by itself is stopped and said to be")
  func stopsByItself() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.listen(1, epoch: 1, on: viewer)
    _ = try await Self.answer(on: viewer)
    sound.fail()
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    close()
    _ = await session
  }

  @Test("a screen whose lock can't be read counts as locked")
  func unreadableLock() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    sound.unlocked.withLock { $0 = false }
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await Self.want(1, .local, on: viewer)
    #expect(try await Self.answer(on: viewer) == SoundState(request: 1, answer: .denied))
    #expect(sound.counts.withLock { $0.prepared } == 0)
    close()
    _ = await session
  }

  @Test("ending the session from here stops the sound before the goodbye, so nothing more is sent")
  func endStops() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    let (ended, end) = AsyncStream<Closing>.makeStream()
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, ended: ended)
    try await Self.listen(1, epoch: 1, on: viewer)
    _ = try await Self.answer(on: viewer)
    end.yield(.goodbye)
    _ = try await SessionFixture.next(on: viewer) { $0 == .notice(.ended) ? true : nil }
    sound.play(.sound([0xFC], at: 1))
    close()
    _ = await session
    #expect(sound.counts.withLock { $0.stopped } == 1)
    await #expect(throws: LinkError.self) {
      try await viewer.datagrams.receive()
    }
  }
}
