import EchoLink
import EchoTestClock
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
  let seal = TestSeal.make()

  // A speaker that counts what it was opened for and stopped, and the frames of sound it played, not silence, when
  // the test plays a chunk; it waits as it opens when told to, and its output goes away when the test says.
  final class Speaker: Sendable {
    let counts = Mutex((opened: 0, frames: 0, stopped: 0))
    let opening = Mutex<(@Sendable () async -> Void)?>(nil)
    // The outputs there, and the default: 1 the headphones, 2 the speaker beside them.
    let outputs = Mutex<(there: Set<UInt32>, current: UInt32)>(([1, 2], 1))
    private let pulling = Mutex<(pull: SoundOutput.Pull, channels: Int)?>(nil)
    // What the speaker open now tells as it follows a new output.
    private let following = Mutex<(@Sendable (OutputMark) -> Void)?>(nil)

    var output: SoundOutput {
      SoundOutput(
        open: { channels, pull, _, moved in
          self.counts.withLock { $0.opened += 1 }
          self.following.withLock { $0 = moved }
          if let opening = self.opening.withLock({ $0 }) {
            await opening()
          }
          self.pulling.withLock { $0 = (pull, channels) }
          return SoundSink {
            self.pulling.withLock { $0 = nil }
            self.counts.withLock { $0.stopped += 1 }
          }
        },
        mark: { OutputMark(output: .device(OutputMark.Device(self.outputs.withLock { $0.current }))) },
        lost: { mark in mark.gone(losses: 0) { device in self.outputs.withLock { $0.there.contains(device.id) } } }
      )
    }

    // The headphones taken out: the speaker beside them takes over.
    func headphonesOut() {
      outputs.withLock { $0 = ([2], 2) }
    }

    // The default output moves to this device, the one before still there, and the speaker open follows it.
    func follow(to id: UInt32) {
      outputs.withLock { $0 = ($0.there.union([id]), id) }
      following.withLock { $0 }?(OutputMark(output: .device(OutputMark.Device(id))))
    }

    // A device goes, and the default moves to another.
    func remove(_ id: UInt32, defaultTo next: UInt32) {
      outputs.withLock { $0 = ($0.there.subtracting([id]), next) }
    }

    // Plays one 10 ms chunk, as the speaker's clock would.
    func playChunk() {
      guard let (pull, channels) = pulling.withLock({ $0 }) else {
        return
      }
      var chunk = [Float](repeating: 0, count: 480 * channels)
      pull(&chunk, 480)
      let sounding = stride(from: 0, to: chunk.count, by: channels)
        .filter { chunk[$0] != 0 }
        .count
      counts.withLock { $0.frames += sounding }
    }
  }

  // The shared Mac's sound: Apple's encoder for the profile, playing what the test hands `tone`.
  final class Mac: Sendable {
    let carry = Mutex<(@Sendable ([Float]) -> Void)?>(nil)
    let started = Mutex(0)

    var sounding: Sounding {
      Sounding(
        prepare: { profile, carry, _ in
          guard let encoder = SoundEncoder(profile: profile) else {
            return nil
          }
          let (cookie, channels) = (encoder.cookie, encoder.channels)
          let held = Mutex(SoundCutter(channels: encoder.channels, frames: encoder.frames, codec: SoundCodec(encoder)))
          let clock = Mutex<UInt64>(0)
          self.carry.withLock { line in
            line = { samples in
              // The capture's clock runs on by what it handed, so its packets follow on without a jump.
              let frames = UInt64(samples.count / channels)
              let at = clock.withLock { time in
                defer { time += frames * 1_000_000_000 / UInt64(SoundProfile.sampleRate) }
                return time
              }
              let chunks = held.withLock { $0.take(samples, at: at) }
              carry(chunks)
            }
          }
          return Listening(
            cookie: cookie,
            start: { stands in
              self.started.withLock { $0 += 1 }
              return stands()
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

  func session(_ speaker: Speaker, states: Recorder<ViewerState>) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample("iPhone"),
      name: "iPhone",
      device: .iPhone,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      soundOutput: speaker.output,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { states.record($0) }
    )
  }

  static func visit(_ link: Link, with session: ViewerSession) async throws(LinkError) {
    _ = try await Admission.enter(
      link,
      calling: "work",
      as: "iPhone",
      device: .iPhone,
      knowsMac: true,
      pause: ManualClock.never
    ) { _ in
      true
    }
    try await session.run(link, name: "work")
  }

  static func serve(_ link: Link, sounding: Sounding, ended: AsyncStream<Closing>) async throws(LinkError) {
    let known = Approval(begin: { true }, ask: { _ in true }, remember: { _ in })
    _ = try await Admission.admit(link, as: "work", paired: true, approval: known, pause: ManualClock.never)
    try await HostSession.run(
      link,
      capturing: .still(listing: [Capturing.shownDisplay]),
      posting: .unlocked,
      sounding: sounding,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in }
    )
  }

  // Whether the session has a display's picture, beside which sound may be asked.
  static func picturing(_ states: Recorder<ViewerState>) -> Bool {
    guard case .connected(let watching) = states.last else {
      return false
    }
    return watching.soundMayPlay
  }

  static func sound(_ states: Recorder<ViewerState>) -> SoundStanding? {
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
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: mac.sounding, ended: ended)
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
    #expect(speaker.counts.withLock { $0.opened } == 0)
    session.wantSound(true)
    await eventually { Self.sound(states) == .on }
    for _ in 0..<20 where speaker.counts.withLock({ $0.frames }) == 0 {
      mac.play(Self.tone(packets: 5))
      await settle()
      speaker.playChunk()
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
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: Mac().sounding, ended: ended)
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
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
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: mac.sounding, ended: ended)
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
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

  @Test("headphones out while a change of network moves the sound to a new speaker stop the press there")
  func outputLostWhileRerouted() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (speaker, mac, states) = (Speaker(), Mac(), Recorder<ViewerState>())
    let session = session(speaker, states: states)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Void? = try? Self.visit(viewer, with: session)
    async let shared: Void? = try? Self.serve(host, sounding: mac.sounding, ended: ended)
    await eventually { Self.sound(states) == .off && Self.picturing(states) }
    session.wantSound(true)
    await eventually { Self.sound(states) == .on }
    // The new speaker is held as it opens, and the output goes away meanwhile, with no speaker open to hear of it.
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
    session.soundNetwork(SoundNetwork(metered: true))
    for await _ in entered {
      break
    }
    speaker.headphonesOut()
    release.finish()
    await eventually { Self.sound(states) == .off && speaker.counts.withLock { $0.stopped } == 2 }
    #expect(Self.sound(states) == .off)
    #expect(speaker.counts.withLock { $0.opened } == 2)
    end.yield(.goodbye)
    _ = await watching
    close()
    _ = await shared
  }
}
