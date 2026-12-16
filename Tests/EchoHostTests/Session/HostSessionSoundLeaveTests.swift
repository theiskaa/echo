import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionSoundLeaveTests {
  private let keys = SessionFixture.keys

  @Test("a viewer the person here hasn't answered for is told so, nothing is made, and a yes sets it up")
  func askedThenAllowed() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let asks = Mutex<[Bool]>([])
    let grant = SoundGrant(leave: nil, ask: { on in asks.withLock { $0.append(on) } })
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.want(1, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .asking))
    await eventually { asks.withLock { $0 } == [true] }
    #expect(asks.withLock { $0 } == [true])
    #expect(sound.counts.withLock { $0.prepared } == 0)
    grant.answer(true)
    let setup = try #require(SoundSetup(epoch: 1, profile: .local, cookie: FakeSound.cookie))
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .configured(setup)))
    close()
    _ = await session
  }

  @Test("a no to a viewer waiting is denied, and it is never heard though the person says yes after")
  func askedThenRefused() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let grant = SoundGrant(leave: nil)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.want(1, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .asking))
    grant.answer(false)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .denied))
    grant.answer(true)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    #expect(sound.counts.withLock { $0.prepared } == 0)
    try await SoundViewer.listen(2, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .listening))
    close()
    _ = await session
  }

  @Test("Stop Sound ends what plays for good, and only a new ask is heard again")
  func stopSound() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let heard = Mutex<[Bool]>([])
    let grant = SoundGrant(leave: true, hearing: { on in heard.withLock { $0.append(on) } })
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    grant.stop()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    #expect(heard.withLock { $0 } == [true, false])
    try await SoundViewer.ready(1, epoch: 1, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    #expect(sound.counts.withLock { $0.started } == 1)
    try await SoundViewer.listen(2, epoch: 2, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .listening))
    close()
    _ = await session
  }

  @Test("a no while sound plays stops it at once, and a yes after lets only a new ask be heard")
  func refusedWhilePlaying() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let grant = SoundGrant(leave: true)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    grant.answer(false)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    try await SoundViewer.want(2, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .denied))
    grant.answer(true)
    try await SoundViewer.listen(3, epoch: 2, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 3, answer: .listening))
    close()
    _ = await session
  }

  @Test("a viewer waiting for the person that mutes is told off, the question goes, and a later yes starts nothing")
  func mutedWhileAsking() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let asks = Mutex<[Bool]>([])
    let grant = SoundGrant(leave: nil, ask: { on in asks.withLock { $0.append(on) } })
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.want(1, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .asking))
    try await SoundViewer.want(2, nil, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .off))
    await eventually { asks.withLock { $0 } == [true, false] }
    #expect(asks.withLock { $0 } == [true, false])
    grant.answer(true)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    #expect(sound.counts.withLock { $0.prepared } == 0)
    close()
    _ = await session
  }

  @Test("an ask the screen locking ended before the person answered is stopped, not refused, and the question goes")
  func lockedWhileAsking() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let asks = Mutex<[Bool]>([])
    let grant = SoundGrant(leave: nil, ask: { on in asks.withLock { $0.append(on) } })
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.want(1, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .asking))
    hands.lock(true)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    await eventually { asks.withLock { $0 } == [true, false] }
    #expect(asks.withLock { $0 } == [true, false])
    close()
    _ = await session
  }

  @Test("a viewer let in once hears nothing, whatever is answered for its key while it is in")
  func letInOnce() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    let grant = SoundGrant(leave: true, paired: false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    grant.answer(true)
    try await SoundViewer.want(1, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .denied))
    #expect(sound.counts.withLock { $0.prepared } == 0)
    close()
    _ = await session
  }

  @Test("Stop Sound then an ask in another profile before the viewer heard so stops the press, and nothing restarts")
  func stopThenAskedAgain() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    // The owner is held as it says the viewer hears, so the stop and the new ask both wait for it.
    let (held, letGo) = AsyncStream<Void>.makeStream()
    defer { letGo.finish() }
    let grant = SoundGrant(
      leave: true,
      hearing: { on in
        guard on else {
          return
        }
        for await _ in held {
          break
        }
      }
    )
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    grant.stop()
    try await SoundViewer.want(2, .cellular, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    letGo.yield()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .stopped))
    // The owner answers asks in turn: the mute answered, nothing was set up before it.
    try await SoundViewer.want(3, nil, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 3, answer: .off))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 1, stopped: 1))
    close()
    _ = await session
  }

  @Test("Stop Sound while the press stops for a change of network, then another change, stops the press for good")
  func stopWhileReplaced() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    // The owner is held as it stops what it served, so Stop Sound and the next ask both come while it stops.
    let (held, letStop) = AsyncStream<Void>.makeStream()
    defer { letStop.finish() }
    sound.stopping.withLock {
      $0 = {
        for await _ in held {
          break
        }
      }
    }
    let grant = SoundGrant(leave: true)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    try await SoundViewer.want(2, .cellular, on: viewer)
    await eventually { sound.counts.withLock { $0.stopped } == 1 }
    grant.stop()
    try await SoundViewer.want(3, .poorPath, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    letStop.finish()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 3, answer: .stopped))
    // The owner answers asks in turn: the mute answered, nothing was set up before it.
    try await SoundViewer.want(4, nil, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 4, answer: .off))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 1, stopped: 1))
    close()
    _ = await session
  }

  @Test("Stop Sound, then the viewer stopping its press and pressing again before the Mac took either up, is heard")
  func stopThenPressedAgain() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    // The owner is held as it says the viewer hears, so the stop, the mute and the new press all wait for it.
    let (held, letGo) = AsyncStream<Void>.makeStream()
    defer { letGo.finish() }
    let grant = SoundGrant(
      leave: true,
      hearing: { on in
        guard on else {
          return
        }
        for await _ in held {
          break
        }
      }
    )
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    grant.stop()
    try await SoundViewer.want(2, nil, on: viewer)
    try await SoundViewer.want(3, .local, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    letGo.finish()
    let setup = try #require(SoundSetup(epoch: 2, profile: .local, cookie: FakeSound.cookie))
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 3, answer: .configured(setup)))
    #expect(sound.counts.withLock { $0 } == (prepared: 2, started: 1, stopped: 1))
    close()
    _ = await session
  }

  @Test("Stop Sound while the press stops for a change of network ends the press, though no ask came after it yet")
  func stopBeforeReplaced() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    // The owner is held as it stops what it served, so Stop Sound comes while it stops.
    let (held, letStop) = AsyncStream<Void>.makeStream()
    defer { letStop.finish() }
    sound.stopping.withLock {
      $0 = {
        for await _ in held {
          break
        }
      }
    }
    let grant = SoundGrant(leave: true)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    try await SoundViewer.want(2, .cellular, on: viewer)
    await eventually { sound.counts.withLock { $0.stopped } == 1 }
    grant.stop()
    letStop.finish()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .stopped))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 1, stopped: 1))
    close()
    _ = await session
  }
}
