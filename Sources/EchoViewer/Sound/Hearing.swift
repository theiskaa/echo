import EchoWire
import Foundation
import Synchronization

/// What one link's sound plays: the setup the shared Mac made, its queue, its decoder and what waits to play, from the
/// moment a setup is prepared until it stops. A prepared setup plays nothing until it is told to, once its ready is
/// committed, so nothing reaches the speaker before the person's ask is sure. The session's one datagram reader hands
/// it each datagram, and the speaker pulls each chunk on its own clock; a missing packet is given up by
/// ``reorderWait`` at the latest. A missing packet, one that can't be decoded and one the decoder fails on each cost
/// their time in silence, faded.
final class Hearing: Sendable {
  /// How long a packet waits for an earlier one before that one is given up: two of 10 ms.
  static let reorderWait = Duration.milliseconds(20)

  private struct Playing {
    let epoch: UInt32
    var queue: SoundQueue
    let decoder: SoundDecoder
    var playout: Playout
    var plays = false
    var tally = HearingTally()
  }

  private let output: SoundOutput
  private let now: @Sendable () -> Duration
  private let playing = Mutex<Playing?>(nil)
  private let woken: AsyncStream<Void>
  private let wake: AsyncStream<Void>.Continuation
  private let sink = Mutex<SoundSink?>(nil)
  // The stop of a speaker silenced at once, which ``stop()`` still waits for.
  private let stopping = Mutex<Task<Void, Never>?>(nil)

  /// Hearing through an output, timing what arrives by `now`.
  ///
  /// - Parameters:
  ///   - output: The speaker.
  ///   - now: The time now, from any fixed moment.
  init(output: SoundOutput, now: @escaping @Sendable () -> Duration = Hearing.uptime) {
    self.output = output
    self.now = now
    (woken, wake) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// The time since this device started, as the queue's waits are timed.
  @Sendable static func uptime() -> Duration {
    .nanoseconds(Int64(clamping: DispatchTime.now().uptimeNanoseconds))
  }

  /// The frames that wait before a profile's sound starts, and that it is kept at: a packet's length waits while
  /// a late one is waited for, and two packets more for the network's unevenness, 40 ms for 10 ms packets.
  ///
  /// - Parameter profile: The profile.
  /// - Returns: The frames.
  static func target(for profile: SoundProfile) -> Int {
    let reorder = Int(reorderWait / .seconds(1) * Double(SoundProfile.sampleRate))
    return reorder + 2 * profile.samplesPerPacket
  }

  /// How many packets of a profile the queue lets wait for one missing: as many as arrive in ``reorderWait``, and
  /// one more, so even a profile whose packet lasts the whole wait lets one come ahead of its turn.
  ///
  /// - Parameter profile: The profile.
  /// - Returns: The packets, 2 or more.
  static func depth(for profile: SoundProfile) -> Int {
    Int(reorderWait / profile.packetDuration) + 1
  }

  /// Gets ready for a setup, playing nothing yet: the decoder told its cookie, the speaker opened, and the reader
  /// woken.
  ///
  /// - Parameters:
  ///   - setup: The setup.
  ///   - ended: Called once if the speaker's output changes under it, after what played is silenced.
  /// - Returns: Whether it is ready.
  func prepare(_ setup: SoundSetup, ended: @escaping @Sendable () -> Void) async -> Bool {
    await stop()
    let epoch = setup.epoch
    let made = playing.withLock { playing in
      guard let decoder = SoundDecoder(setup) else {
        return false
      }
      let target = Self.target(for: setup.profile)
      playing = Playing(
        epoch: epoch,
        queue: SoundQueue(epoch: epoch, depth: Self.depth(for: setup.profile), reorderWait: Self.reorderWait),
        decoder: decoder,
        playout: Playout(channels: setup.profile.channels, target: target, most: 2 * target)
      )
      return true
    }
    guard made else {
      return false
    }
    let opened = await output.open(setup.profile.channels) { [weak self] chunk in
      // Once nothing plays here the speaker plays silence, never what it played before.
      guard let self else {
        for index in chunk.indices {
          chunk[index] = 0
        }
        return
      }
      self.pull(epoch, into: &chunk)
    } _: { [weak self] in
      self?.silence(epoch)
      ended()
    }
    guard let opened else {
      playing.withLock { $0 = nil }
      return false
    }
    // Stopped meanwhile: the speaker just opened goes too.
    guard playing.withLock({ $0?.epoch == epoch }) else {
      await opened.stop()
      return false
    }
    sink.withLock { $0 = opened }
    wake.yield()
    return true
  }

  /// Plays what arrives for a prepared setup from now, unless it was silenced or replaced.
  ///
  /// - Parameter epoch: The setup's epoch.
  /// - Returns: Whether it is the setup prepared now, which plays.
  func play(_ epoch: UInt32) -> Bool {
    playing.withLock { playing in
      guard playing?.epoch == epoch else {
        return false
      }
      playing?.plays = true
      return true
    }
  }

  /// Takes a datagram's sound in, if it is the playing setup's; any other, or one that can't be read, is dropped.
  ///
  /// - Parameter datagram: The datagram.
  func take(_ datagram: Data) {
    guard let packet = try? SoundPacket(datagram: datagram) else {
      return
    }
    let now = now()
    playing.withLock { playing in
      // Taken out while it changes, so its stores are changed in place rather than copied.
      guard var current = playing, current.plays else {
        return
      }
      playing = nil
      current.tally.arrived += 1
      let pieces = current.queue.put(SoundPacketArrival(packet), at: now)
      Self.play(pieces, in: &current)
      playing = current
    }
  }

  /// Silences what plays at once, whatever the network or the session's sound is doing: nothing more is taken or
  /// played, and the speaker stops on its own. Only the setup of `epoch` is silenced when one is given.
  ///
  /// - Parameter epoch: The setup to silence; any when nil.
  func silence(_ epoch: UInt32? = nil) {
    let silenced = playing.withLock { playing -> Playing? in
      guard let current = playing, epoch == nil || current.epoch == epoch else {
        return nil
      }
      playing = nil
      return current
    }
    guard let silenced else {
      return
    }
    Self.log(silenced)
    guard let stopped = sink.withLock({ $0.take() }) else {
      return
    }
    // Unstructured: the speaker stops on its own actor, playing only silence meanwhile; ``stop()`` waits for it.
    let stop = Task { await stopped.stop() }
    stopping.withLock { $0 = stop }
  }

  /// Stops playing, if anything plays, and logs what it heard; a speaker silenced before is waited for too.
  func stop() async {
    if let ended = playing.withLock({ $0.take() }) {
      Self.log(ended)
    }
    let stopped = sink.withLock { $0.take() }
    await stopped?.stop()
    await stopping.withLock { $0.take() }?.value
  }

  /// What the setup playing now has done so far; nil while nothing plays.
  var counts: SoundCounts? {
    playing.withLock { playing in
      guard let current = playing, current.plays else {
        return nil
      }
      return current.tally.counts(queue: current.queue, playout: current.playout)
    }
  }

  /// Waits for the first setup.
  ///
  /// - Returns: True once it is ready; false when cancelled first.
  func waitForSetup() async -> Bool {
    for await _ in woken {
      return true
    }
    return false
  }

  // The speaker's next chunk: what waited long enough for one missing goes on first. Silence once the setup is
  // silenced or replaced.
  private func pull(_ epoch: UInt32, into chunk: inout [Float]) {
    let now = now()
    let played = playing.withLock { playing -> Bool in
      guard var current = playing, current.epoch == epoch else {
        return false
      }
      playing = nil
      if current.plays {
        Self.play(current.queue.due(at: now), in: &current)
      }
      current.playout.pull(into: &chunk)
      playing = current
      return true
    }
    if !played {
      for index in chunk.indices {
        chunk[index] = 0
      }
    }
  }

  // What one setup heard, in counts alone, once it stops playing.
  private static func log(_ ended: Playing) {
    guard ended.plays else {
      return
    }
    let line = ended.tally.logLine(queue: ended.queue, playout: ended.playout.counts)
    Log.sound.notice("Heard: \(line, privacy: .public)")
  }

  // Each piece in order: sound decoded, a packet's time of silence for one missing or that couldn't be decoded, and
  // at silence an end, after which the decoder starts afresh.
  private static func play(_ pieces: [SoundPiece], in current: inout Playing) {
    let frames = current.decoder.frames
    for piece in pieces {
      switch piece {
      case .sound(let opus):
        guard let samples = current.decoder.decode(opus) else {
          current.tally.undecoded += 1
          current.playout.gap(frames)
          continue
        }
        // A packet the decoder took but gave nothing for, as at a run's start, still costs its time.
        if samples.isEmpty {
          current.playout.gap(frames)
        } else {
          current.playout.push(samples)
        }
      case .missing:
        current.tally.missing += 1
        current.playout.gap(frames)
      case .quiet:
        current.playout.end()
        current.decoder.reset()
      }
    }
  }
}
