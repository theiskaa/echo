import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

/// What ends the shared Mac's sound for good, however it races what is under way: a lock seen through, the grant
/// withdrawn, a send already chosen, a capture that never answers, a viewer gone unheard and a send that keeps failing.
@Suite(.timeLimit(.minutes(1)))
struct HostSessionSoundEndsTests {
  private let keys = SessionFixture.keys

  // A capture start held until the test lets it go, saying when it began.
  private static func holdStarts(
    _ sound: FakeSound
  ) -> (entered: AsyncStream<Void>, release: AsyncStream<Void>.Continuation) {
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
    return (entered, release)
  }

  private static func first(_ stream: AsyncStream<Void>) async {
    for await _ in stream {
      break
    }
  }

  @Test("a lock and an unlock while the capture starts end the ask for good, and only a new ask is heard")
  func lockSeenThrough() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    let (entered, release) = Self.holdStarts(sound)
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    await Self.first(entered)
    hands.lock(true)
    try await SoundViewer.notice(.locked, on: viewer)
    hands.lock(false)
    try await SoundViewer.notice(.unlocked, on: viewer)
    release.yield()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 1, stopped: 1))
    sound.play(.sound([0xFC], at: 1))
    sound.starting.withLock { $0 = nil }
    try await SoundViewer.listen(2, epoch: 2, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .listening))
    sound.play(.sound([0xFD], at: 2))
    // Datagrams arrive in order here: had the one of the first ask gone, it would be read first.
    #expect(try SoundPacket(datagram: try await viewer.datagrams.receive()).epoch == 2)
    close()
    _ = await session
  }

  @Test("the grant withdrawn stops what plays at once, and every ask after is denied")
  func withdrawn() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound, grant) = (FakeHands(), FakeSound(), SoundGrant(leave: true))
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, soundGrant: grant)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    grant.withdraw()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    try await SoundViewer.want(2, .local, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 2, answer: .denied))
    #expect(sound.counts.withLock { $0.prepared } == 1)
    close()
    _ = await session
  }

  @Test("a datagram already chosen when the lock comes is held back at the moment it would go")
  func chosenSendWithheld() async throws {
    let (entered, enter) = AsyncStream<Void>.makeStream()
    let (held, release) = AsyncStream<Void>.makeStream()
    let sends = Mutex(0)
    // The first send waits between being chosen and going, as one would on a slow channel.
    let (viewer, host, close) = Link.memoryPair(
      viewer: keys.viewer,
      host: keys.host,
      submitting: {
        guard
          sends.withLock({ count in
            defer { count += 1 }
            return count == 0
          })
        else {
          return
        }
        enter.yield()
        for await _ in held {
          break
        }
      }
    )
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    _ = try await SoundViewer.answer(on: viewer)
    sound.play(.sound([0xFC], at: 1))
    await Self.first(entered)
    hands.lock(true)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .stopped))
    release.yield()
    hands.lock(false)
    try await SoundViewer.notice(.unlocked, on: viewer)
    try await SoundViewer.listen(2, epoch: 2, on: viewer)
    _ = try await SoundViewer.answer(on: viewer)
    sound.play(.sound([0xFD], at: 2))
    #expect(try SoundPacket(datagram: try await viewer.datagrams.receive()).epoch == 2)
    close()
    _ = await session
  }

  @Test("a capture start that never answers leaves sound unavailable in time, and stops if it answers later")
  func startNeverAnswers() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound, clock) = (FakeHands(), FakeSound(), ManualClock())
    let (entered, release) = Self.holdStarts(sound)
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, on: clock)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    await Self.first(entered)
    let answered = Mutex<SoundState?>(nil)
    let reading = Task {
      let state = try await SoundViewer.answer(on: viewer)
      answered.withLock { $0 = state }
    }
    await eventually {
      clock.advance(by: SoundLimits.startLasts)
      return answered.withLock { $0 != nil }
    }
    try await reading.value
    #expect(answered.withLock { $0 } == SoundState(request: 1, answer: .unavailable))
    release.yield()
    await eventually { sound.counts.withLock { $0.stopped } == 2 }
    close()
    _ = await session
  }

  @Test("a viewer unheard on the control lane for the lease's length stops hearing, as its mute may be lost")
  func leaseLapses() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound, clock) = (FakeHands(), FakeSound(), ManualClock())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding, on: clock)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 1, answer: .listening))
    let answered = Mutex<SoundState?>(nil)
    let reading = Task {
      let state = try await SoundViewer.answer(on: viewer)
      answered.withLock { $0 = state }
    }
    await eventually {
      clock.advance(by: SoundLimits.leaseCheck)
      return answered.withLock { $0 != nil }
    }
    try await reading.value
    #expect(answered.withLock { $0 } == SoundState(request: 1, answer: .stopped))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    close()
    _ = await session
  }

  @Test("asks that a newer one replaced while the capture started are never set up or answered")
  func staleAsksCoalesce() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let (hands, sound) = (FakeHands(), FakeSound())
    let (entered, release) = Self.holdStarts(sound)
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    await Self.first(entered)
    try await SoundViewer.want(2, .local, on: viewer)
    try await SoundViewer.want(3, .tailnet, on: viewer)
    try await SoundViewer.want(4, nil, on: viewer)
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    release.yield()
    #expect(try await SoundViewer.answer(on: viewer) == SoundState(request: 4, answer: .off))
    #expect(sound.counts.withLock { $0 } == (prepared: 1, started: 1, stopped: 1))
    close()
    _ = await session
  }

  @Test("a connection that keeps refusing the sound leaves it unavailable, the capture stopped and the session on")
  func refusedSends() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host, fate: { _ in .refused })
    let (hands, sound) = (FakeHands(), FakeSound())
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, sounding: sound.sounding)
    try await SoundViewer.listen(1, epoch: 1, on: viewer)
    _ = try await SoundViewer.answer(on: viewer)
    let answered = Mutex<SoundState?>(nil)
    let reading = Task {
      let state = try await SoundViewer.answer(on: viewer)
      answered.withLock { $0 = state }
    }
    // Played as the capture would, until the sender has had its run of refusals.
    await eventually {
      sound.play(.sound([0xFC], at: 1))
      await settle(turns: 10)
      return answered.withLock { $0 != nil }
    }
    try await reading.value
    #expect(answered.withLock { $0 } == SoundState(request: 1, answer: .unavailable))
    #expect(sound.counts.withLock { $0.stopped } == 1)
    #expect(try await SessionFixture.answered(probe: 9, on: viewer))
    close()
    _ = await session
  }
}
