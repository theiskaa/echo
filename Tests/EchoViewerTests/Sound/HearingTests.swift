import EchoTestClock
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

@Suite(.timeLimit(.minutes(1)))
struct HearingTests {
  // A speaker the test plays a chunk at a time, counting the frames of sound, not silence, it played, and saying each
  // time it stops.
  private final class Speaker: Sendable {
    // The outputs there: 1 the headphones, 2 the speaker beside them.
    let there = Mutex<Set<UInt32>>([1, 2])
    let counts = Mutex((opened: 0, sounding: 0, stopped: 0))
    let stops: AsyncStream<Void>
    private let stopped: AsyncStream<Void>.Continuation
    private let pulling = Mutex<SoundOutput.Pull?>(nil)
    // What the speaker open now tells as it follows a new output.
    let following = Mutex<(@Sendable (OutputMark) -> Void)?>(nil)

    init() {
      (stops, stopped) = AsyncStream.makeStream()
    }

    var output: SoundOutput {
      SoundOutput(
        open: { _, pull, _, moved in
          self.counts.withLock { $0.opened += 1 }
          self.pulling.withLock { $0 = pull }
          self.following.withLock { $0 = moved }
          return SoundSink {
            self.pulling.withLock { $0 = nil }
            self.counts.withLock { $0.stopped += 1 }
            self.stopped.yield()
          }
        },
        mark: { .on(1) },
        lost: { mark in mark.gone(losses: 0) { device in self.there.withLock { $0.contains(device.id) } } }
      )
    }

    // Plays chunks of 10 ms, stereo, and says how many frames of them were sound.
    @discardableResult
    func play(chunks: Int) -> Int {
      var sounding = 0
      for _ in 0..<chunks {
        guard let pull = pulling.withLock({ $0 }) else {
          return sounding
        }
        var chunk = [Float](repeating: 0, count: 960)
        pull(&chunk, 480)
        sounding +=
          stride(from: 0, to: chunk.count, by: 2)
          .filter { chunk[$0] != 0 }
          .count
      }
      counts.withLock { $0.sounding += sounding }
      return sounding
    }
  }

  // Apple's own cookie for Opus at 48 kHz in stereo, 10 ms packets, as its encoder gives it.
  private static let cookie = Data([
    0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0xBB, 0x80, 0x00, 0x00, 0x01, 0xE0, 0xFF, 0xFF, 0xFC, 0x18, 0x00, 0x00, 0x00,
    0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  ])

  private static func datagram(_ sequence: UInt32, epoch: UInt32 = 7, opus: Data) throws -> Data {
    let packet = try #require(SoundPacket(epoch: epoch, run: 1, sequence: sequence, firstSample: 0, opus: opus))
    return packet.datagram()
  }

  @Test(
    "a lost packet is waited for 20 ms at most, checked every 10 ms, and 60 ms waits before sound starts, 150 ms at most"
  )
  func rules() {
    #expect(Hearing.reorderWait == .milliseconds(20))
    #expect(Hearing.tickEvery == .milliseconds(10))
    #expect(SoundJitter.least == 2_880)
    #expect(SoundJitter.most == 7_200)
    #expect(Hearing.depth(for: .local) == 3)
    #expect(Hearing.depth(for: .tailnet) == 2)
  }

  @Test("nothing is opened before a setup, and a setup that can't open the speaker isn't ready")
  func noSpeaker() async throws {
    let hearing = Hearing(output: .none, now: { .zero }, tick: ManualClock.never)
    let setup = try #require(SoundSetup(epoch: 1, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(setup) {} == false)
  }

  @Test("silencing stops the speaker at once and takes nothing more, while a silence for another setup does nothing")
  func silence() async throws {
    let speaker = Speaker()
    let hearing = Hearing(output: speaker.output, now: { .zero }, tick: ManualClock.never)
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(setup) {})
    #expect(hearing.play(7))
    hearing.silence(6)
    #expect(speaker.counts.withLock { $0.stopped } == 0)
    hearing.silence()
    var stops = speaker.stops.makeAsyncIterator()
    await stops.next()
    #expect(speaker.counts.withLock { $0.stopped } == 1)
    hearing.take(try Self.datagram(0, opus: Data([0xF0])))
    #expect(speaker.play(chunks: 1) == 0)
    await hearing.stop()
    #expect(speaker.counts.withLock { $0.stopped } == 1)
  }

  @Test("a setup ticks on the clock it was given every 10 ms, and a mute ends the ticking with one stop of the speaker")
  func ticksUntilMuted() async throws {
    let speaker = Speaker()
    let clock = ManualClock()
    let hearing = Hearing(output: speaker.output, now: { .zero }, tick: { try await clock.sleep(for: $0) })
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(setup) {})
    #expect(hearing.play(7))
    await clock.until(asleep: .milliseconds(10))
    clock.advance(by: .milliseconds(10))
    await clock.until(asleep: .milliseconds(10))
    #expect(clock.sleeping == 1)
    hearing.silence()
    #expect(clock.sleeping == 0)
    await hearing.stop()
    #expect(speaker.counts.withLock { $0.stopped } == 1)
  }

  @Test("a setup that replaces another ticks alone, and the speaker of the one replaced stops once")
  func replacedTicksAlone() async throws {
    let speaker = Speaker()
    let clock = ManualClock()
    let hearing = Hearing(output: speaker.output, now: { .zero }, tick: { try await clock.sleep(for: $0) })
    let first = try #require(SoundSetup(epoch: 7, profile: .local, cookie: Self.cookie))
    let second = try #require(SoundSetup(epoch: 8, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(first) {})
    await clock.until(asleep: .milliseconds(10))
    #expect(await hearing.prepare(second) {})
    await clock.until(asleep: .milliseconds(10))
    #expect(clock.sleeping == 1)
    #expect(speaker.counts.withLock { $0.stopped } == 1)
    #expect(!hearing.play(7))
    #expect(hearing.play(8))
    clock.advance(by: .milliseconds(10))
    await clock.until(asleep: .milliseconds(10))
    #expect(clock.sleeping == 1)
    await hearing.stop()
    #expect(clock.sleeping == 0)
    #expect(speaker.counts.withLock { $0.stopped } == 2)
  }

  @Test("the output pressed on gone after the setup was made, before it plays, ends it as its speaker would have")
  func outputGoneBeforePlay() async throws {
    let speaker = Speaker()
    let hearing = Hearing(output: speaker.output, now: { .zero }, tick: ManualClock.never)
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: Self.cookie))
    let ended = Mutex(0)
    #expect(await hearing.prepare(setup, on: .on(1)) { ended.withLock { $0 += 1 } })
    speaker.there.withLock { $0 = [2] }
    #expect(!hearing.play(7))
    #expect(ended.withLock { $0 } == 1)
    var stops = speaker.stops.makeAsyncIterator()
    await stops.next()
    #expect(speaker.counts.withLock { $0.stopped } == 1)
    // A setup whose press was made on the speaker that took over plays.
    let next = try #require(SoundSetup(epoch: 8, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(next, on: .on(2)) {})
    #expect(hearing.play(8))
    await hearing.stop()
  }

  @Test("a setup whose speaker followed a new output plays as long as that one is there, whatever became of the first")
  func playsOnTheOutputFollowed() async throws {
    let speaker = Speaker()
    let hearing = Hearing(output: speaker.output, now: { .zero }, tick: ManualClock.never)
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: Self.cookie))
    let moved = Mutex<[OutputMark]>([])
    let followed: @Sendable (OutputMark) -> Void = { mark in moved.withLock { $0.append(mark) } }
    #expect(await hearing.prepare(setup, on: .on(1), moved: followed, ended: {}))
    speaker.following.withLock { $0 }?(.on(2))
    #expect(moved.withLock { $0 } == [.on(2)])
    speaker.there.withLock { $0 = [2] }
    #expect(hearing.play(7))
    await hearing.stop()
  }
}
