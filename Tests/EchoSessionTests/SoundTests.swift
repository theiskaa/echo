import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// What the shared Mac plays reaches the viewer's speaker only after a press, through Apple's Opus both ways, and every
/// new link starts silent.
@Suite(.timeLimit(.minutes(1)))
struct SoundTests {
  private let seal = TestSeal.make()

  // A speaker that counts what it was opened for, played and stopped, and waits as it opens when told to.
  private final class Speaker: Sendable {
    let counts = Mutex((opened: 0, frames: 0, stopped: 0))
    let opening = Mutex<(@Sendable () async -> Void)?>(nil)

    var output: SoundOutput {
      SoundOutput { channels, _ in
        self.counts.withLock { $0.opened += 1 }
        if let opening = self.opening.withLock({ $0 }) {
          await opening()
        }
        return SoundSink(
          play: { samples in self.counts.withLock { $0.frames += samples.count / channels } },
          stop: { self.counts.withLock { $0.stopped += 1 } }
        )
      }
    }
  }

  // The shared Mac's sound: Apple's encoder for the profile, playing what the test hands `tone`.
  private final class Mac: Sendable {
    let carry = Mutex<(@Sendable ([Float]) -> Void)?>(nil)
    let started = Mutex(0)

    var sounding: Sounding {
      Sounding(
        prepare: { profile, carry, _ in
          guard let encoder = SoundEncoder(profile: profile) else {
            return nil
          }
          let cookie = encoder.cookie
          let held = Mutex(encoder)
          let clock = Mutex<UInt64>(0)
          self.carry.withLock { line in
            line = { samples in
              let at = clock.withLock { time in
                defer { time += 10_000_000 }
                return time
              }
              let chunks = held.withLock { $0.take(samples, at: at) }
              chunks.forEach(carry)
            }
          }
          return Listening(
            cookie: cookie,
            start: {
              self.started.withLock { $0 += 1 }
              return true
            },
            stop: {}
          )
        }
      )
    }

    func play(_ samples: [Float]) {
      let line = carry.withLock { $0 }
      line?(samples)
    }
  }

  private func session(_ speaker: Speaker, states: Recorder<ViewerState>) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample("iPhone"),
      name: "iPhone",
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      soundOutput: speaker.output,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { states.record($0) }
    )
  }

  private static func visit(_ link: Link, with session: ViewerSession) async throws(LinkError) -> Link? {
    _ = try await Admission.enter(link, calling: "work", as: "iPhone", knowsMac: true, pause: ManualClock.never) { _ in
      true
    }
    return try await session.run(link, name: "work")
  }

  private static func serve(_ link: Link, sounding: Sounding, ended: AsyncStream<Closing>) async throws(LinkError) {
    let known = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
    _ = try await Admission.admit(link, as: "work", paired: true, approval: known, pause: ManualClock.never)
    try await HostSession.run(
      link,
      capturing: .still,
      posting: .unlocked,
      sounding: sounding,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in }
    )
  }

  private static func sound(_ states: Recorder<ViewerState>) -> SoundStanding? {
    guard case .connected(let watching) = states.last else {
      return nil
    }
    return watching.sound
  }

  // A quiet tone for `packets` packets of 10 ms, stereo.
  private static func tone(packets: Int) -> [Float] {
    let frames = 0..<(480 * packets)
    return frames.flatMap { frame in
      let value = Float(0.1 * sin(Double(frame) * 2 * Double.pi * 440 / 48_000))
      return [value, value]
    }
  }

  @Test("a press plays what the shared Mac plays on the speaker, and a second press stops it and closes the speaker")
  func pressPlays() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (speaker, mac, states) = (Speaker(), Mac(), Recorder<ViewerState>())
    let session = session(speaker, states: states)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Link?? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: mac.sounding, ended: ended)
    await eventually { Self.sound(states) == .off }
    #expect(speaker.counts.withLock { $0.opened } == 0)
    session.wantSound(true)
    await eventually { Self.sound(states) == .on }
    for _ in 0..<10 where speaker.counts.withLock({ $0.frames }) == 0 {
      mac.play(Self.tone(packets: 5))
      await settle()
    }
    #expect(speaker.counts.withLock { $0.frames } > 0)
    session.wantSound(false)
    await eventually { Self.sound(states) == .off && speaker.counts.withLock { $0.stopped } > 0 }
    #expect(speaker.counts.withLock { $0.opened } == 1)
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await shared
  }

  @Test("a press while no link runs is dropped, so the next link starts silent")
  func pressBetweenLinks() async throws {
    let (speaker, states) = (Speaker(), Recorder<ViewerState>())
    let session = session(speaker, states: states)
    session.wantSound(true)
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Link?? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: Mac().sounding, ended: ended)
    await eventually { Self.sound(states) == .off }
    await settle()
    #expect(Self.sound(states) == .off)
    #expect(speaker.counts.withLock { $0.opened } == 0)
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await shared
  }

  @Test("a mute while the speaker opens is never followed by a ready, so the Mac never starts")
  func muteWhileOpening() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (speaker, mac, states) = (Speaker(), Mac(), Recorder<ViewerState>())
    let (held, release) = AsyncStream<Void>.makeStream()
    let (entered, enter) = AsyncStream<Void>.makeStream()
    speaker.opening.withLock {
      $0 = {
        enter.yield()
        for await _ in held {
          break
        }
      }
    }
    let session = session(speaker, states: states)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Link?? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: mac.sounding, ended: ended)
    await eventually { Self.sound(states) == .off }
    session.wantSound(true)
    for await _ in entered {
      break
    }
    session.wantSound(false)
    release.yield()
    await eventually { Self.sound(states) == .off && speaker.counts.withLock { $0.stopped } > 0 }
    await settle()
    #expect(mac.started.withLock { $0 } == 0)
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await shared
  }
}
