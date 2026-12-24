import EchoWire
import Foundation
import Synchronization

/// What one link's sound plays: the setup the shared Mac made, its queue, its decoder and what waits to play, from the
/// moment a setup is prepared until it stops. A prepared setup plays nothing until it is told to, once its ready is
/// committed, so nothing reaches the speaker before the person's ask is sure. The session's one datagram reader hands
/// it each datagram, which is decoded there, and the speaker pulls decoded sound on its own clock, never waiting on a
/// decoder or the queue: what waits to play has a lock of its own, held only to put sound in or take it out. A missing
/// packet is given up ``reorderWait`` after a later one came, as another arrives or, when none does, by the setup's own
/// task, which wakes only while one is missing. A missing packet, one that can't be decoded and one the decoder fails
/// on each cost their time in silence, faded. How much waits to play follows how unevenly the packets arrive
/// (``SoundJitter``) and how much the speaker plays at once.
final class Hearing: Sendable {
  /// How long a packet waits for an earlier one before that one is given up: two of 10 ms.
  static let reorderWait = Duration.milliseconds(20)

  // What the datagram reader works with: the queue, the decoder and the measure of the network.
  private struct Playing {
    let epoch: UInt32
    // The output its press plays on, moved on as the speaker follows a new one, and what is told should that go before
    // it plays.
    var mark: OutputMark
    let ended: @Sendable () -> Void
    var queue: SoundQueue
    let decoder: SoundDecoder
    var jitter: SoundJitter
    // Gives up a missing packet in its time though no other arrives to do it, and what tells it that one is missing.
    let givingUp: Task<Void, Never>
    let gap: AsyncStream<Void>.Continuation
    var plays = false
    var tally = HearingTally()
  }

  // What the speaker works with: the sound waiting to play, and the most it asked for at once.
  private struct Waiting {
    let epoch: UInt32
    var playout: Playout
    var rendering = 0
  }

  // A packet's worth of what the reader hands the speaker, in order.
  private enum Step {
    case sound([Float])
    case gap(Int)
    case end
  }

  private let output: SoundOutput
  private let now: @Sendable () -> Duration
  private let tick: @Sendable (Duration) async throws -> Void
  // Locked before ``waiting`` when both are; the speaker only ever locks ``waiting``.
  private let playing = Mutex<Playing?>(nil)
  private let waiting = Mutex<Waiting?>(nil)
  private let woken: AsyncStream<Void>
  private let wake: AsyncStream<Void>.Continuation
  private let sink = Mutex<SoundSink?>(nil)
  // The stop of a speaker silenced at once, which ``stop()`` still waits for.
  private let stopping = Mutex<Task<Void, Never>?>(nil)

  /// Hearing through an output, timing what arrives by `now`, and waiting on `tick` until a missing packet is given up
  /// while none arrive.
  ///
  /// - Parameters:
  ///   - output: The speaker.
  ///   - now: The time now, from any fixed moment.
  ///   - tick: Waits the time given, or throws once cancelled.
  init(
    output: SoundOutput,
    now: @escaping @Sendable () -> Duration,
    tick: @escaping @Sendable (Duration) async throws -> Void
  ) {
    self.output = output
    self.now = now
    self.tick = tick
    (woken, wake) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// Where the device's output stands now.
  var outputMark: OutputMark {
    output.mark()
  }

  /// Whether the output a press was made on went away since.
  ///
  /// - Parameter mark: The output as it stood at the press.
  /// - Returns: Whether it went.
  @Sendable func lost(_ mark: OutputMark) -> Bool {
    output.lost(mark)
  }

  /// The time since this device started, as the queue's waits are timed.
  @Sendable static func uptime() -> Duration {
    .nanoseconds(Int64(clamping: DispatchTime.now().uptimeNanoseconds))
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
  ///   - mark: The output its press was made on.
  ///   - moved: Called with the output the speaker goes on to each time it follows a new one.
  ///   - ended: Called once if the speaker's output changes under it, or the output pressed on goes before it plays,
  ///     after what played is silenced.
  /// - Returns: Whether it is ready.
  func prepare(
    _ setup: SoundSetup,
    on mark: OutputMark = OutputMark(),
    moved: @escaping @Sendable (OutputMark) -> Void = { _ in },
    ended: @escaping @Sendable () -> Void
  ) async -> Bool {
    await stop()
    let epoch = setup.epoch
    let made = playing.withLock { playing in
      guard let decoder = SoundDecoder(setup) else {
        return false
      }
      let jitter = SoundJitter(packetFrames: setup.profile.samplesPerPacket)
      let (gaps, gap) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
      playing = Playing(
        epoch: epoch,
        mark: mark,
        ended: ended,
        queue: SoundQueue(epoch: epoch, depth: Self.depth(for: setup.profile), reorderWait: Self.reorderWait),
        decoder: decoder,
        jitter: jitter,
        givingUp: giveUp(epoch, at: gaps),
        gap: gap
      )
      let playout = Playout(channels: setup.profile.channels, target: jitter.aim, most: 2 * jitter.aim)
      waiting.withLock { $0 = Waiting(epoch: epoch, playout: playout) }
      return true
    }
    guard made else {
      return false
    }
    let pull: SoundOutput.Pull = { [weak self] chunk, frames in
      // Once nothing plays here the speaker plays silence, never what it played before.
      guard let self else {
        Self.silent(&chunk)
        return
      }
      self.pull(epoch, into: &chunk, frames: frames)
    }
    let gone: @Sendable () -> Void = { [weak self] in
      self?.silence(epoch)
      ended()
    }
    let followed: @Sendable (OutputMark) -> Void = { [weak self] mark in
      self?.playing.withLock { playing in
        if playing?.epoch == epoch {
          playing?.mark = mark
        }
      }
      moved(mark)
    }
    let opened = await output.open(setup.profile.channels, pull, gone, followed)
    guard let opened else {
      silence(epoch)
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

  // Gives up each missing packet of a setup in its time, from when `gaps` says one is missing until none is; nothing
  // else wakes it. A packet that was only late leaves it one wake, when its time would have run out.
  private func giveUp(_ epoch: UInt32, at gaps: AsyncStream<Void>) -> Task<Void, Never> {
    // Unstructured: it waits for the setup's life, and goes when the setup is silenced or stops.
    Task { [weak self, tick] in
      for await _ in gaps {
        while let wait = self?.due(epoch) {
          guard (try? await tick(wait)) != nil else {
            return
          }
        }
      }
    }
  }

  /// Plays what arrives for a prepared setup from now, unless it was silenced or replaced, or the output its press was
  /// made on went away meanwhile, however late that was told: then it ends as its speaker would have.
  ///
  /// - Parameter epoch: The setup's epoch.
  /// - Returns: Whether it is the setup prepared now, which plays.
  func play(_ epoch: UInt32) -> Bool {
    let prepared = playing.withLock { playing in
      playing.flatMap { $0.epoch == epoch ? ($0.mark, $0.ended) : nil }
    }
    guard let (mark, ended) = prepared else {
      return false
    }
    guard !output.lost(mark) else {
      silence(epoch)
      ended()
      return false
    }
    return playing.withLock { playing in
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
      let dropped = current.queue.dropped
      let pieces = current.queue.put(SoundPacketArrival(packet), at: now)
      // Only sound the queue took counts for the network's unevenness: not a copy, an old run or a quiet mark.
      if packet.epoch == current.epoch, !packet.isQuiet, current.queue.dropped == dropped {
        current.jitter.arrived(captured: packet.firstSample, at: now)
      }
      hand(Self.decode(pieces, in: &current), aim: current.jitter)
      if current.queue.deadline != nil {
        current.gap.yield()
      }
      playing = current
    }
  }

  /// Gives up the packets that waited too long for a missing one, as no packet arrived to do it.
  ///
  /// - Parameter epoch: The setup's epoch.
  /// - Returns: How long until the next missing packet is given up; nil while none is missing, or once the setup no
  ///   longer plays here.
  @discardableResult
  func due(_ epoch: UInt32) -> Duration? {
    let now = now()
    return playing.withLock { playing in
      guard var current = playing, current.epoch == epoch, current.plays else {
        return nil
      }
      playing = nil
      hand(Self.decode(current.queue.due(at: now), in: &current), aim: current.jitter)
      let deadline = current.queue.deadline
      playing = current
      return deadline.map { $0 - now }
    }
  }

  /// Silences what plays at once, whatever the network or the session's sound is doing: nothing more is taken or
  /// played, and the speaker stops on its own. Only the setup of `epoch` is silenced when one is given.
  ///
  /// - Parameter epoch: The setup to silence; any when nil.
  func silence(_ epoch: UInt32? = nil) {
    let silenced = playing.withLock { playing -> (Playing, Waiting?)? in
      guard let current = playing, epoch == nil || current.epoch == epoch else {
        return nil
      }
      playing = nil
      return (current, waiting.withLock { $0.take() })
    }
    guard let (silenced, left) = silenced else {
      return
    }
    silenced.givingUp.cancel()
    Self.log(silenced, left)
    guard let stopped = sink.withLock({ $0.take() }) else {
      return
    }
    // Unstructured: the speaker stops on its own actor, playing only silence meanwhile; ``stop()`` waits for it.
    let stop = Task { await stopped.stop() }
    stopping.withLock { $0 = stop }
  }

  /// Stops playing, if anything plays, and logs what it heard; a speaker silenced before is waited for too.
  func stop() async {
    let ended = playing.withLock { playing in
      (playing.take(), waiting.withLock { $0.take() })
    }
    if let stopped = ended.0 {
      stopped.givingUp.cancel()
      Self.log(stopped, ended.1)
    }
    let stopped = sink.withLock { $0.take() }
    await stopped?.stop()
    await stopping.withLock { $0.take() }?.value
  }

  /// What the setup playing now has done so far; nil while nothing plays.
  var counts: SoundCounts? {
    playing.withLock { playing in
      guard let current = playing, current.plays, let playout = waiting.withLock({ $0?.playout }) else {
        return nil
      }
      return current.tally.counts(queue: current.queue, playout: playout)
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

  // The speaker's next frames, on its own thread: sound already decoded, never a decode. Silence once the setup is
  // silenced or replaced.
  private func pull(_ epoch: UInt32, into chunk: inout [Float], frames: Int) {
    let played = waiting.withLock { waiting -> Bool in
      guard var current = waiting, current.epoch == epoch else {
        return false
      }
      waiting = nil
      current.rendering = max(current.rendering, frames)
      current.playout.pull(into: &chunk, frames: frames)
      waiting = current
      return true
    }
    if !played {
      Self.silent(&chunk)
    }
  }

  // Hands the speaker what was decoded, in order, and how much should wait now.
  private func hand(_ steps: [Step], aim jitter: SoundJitter) {
    waiting.withLock { waiting in
      guard var current = waiting else {
        return
      }
      waiting = nil
      current.playout.aim(jitter.aim(rendering: current.rendering))
      for step in steps {
        switch step {
        case .sound(let samples):
          current.playout.push(samples)
        case .gap(let frames):
          current.playout.gap(frames)
        case .end:
          current.playout.end()
        }
      }
      waiting = current
    }
  }

  // Silence for the speaker: all the chunk holds, so at least the frames it asked for.
  private static func silent(_ chunk: inout [Float]) {
    for index in chunk.indices {
      chunk[index] = 0
    }
  }

  // What one setup heard, in counts alone, once it stops playing.
  private static func log(_ ended: Playing, _ left: Waiting?) {
    guard ended.plays, let playout = left?.playout else {
      return
    }
    let line = ended.tally.logLine(queue: ended.queue, playout: playout.counts)
    Log.sound.notice("Heard: \(line, privacy: .public)")
  }

  // Each piece in order: sound decoded, a packet's time of silence for one missing or that couldn't be decoded, and
  // at silence an end, after which the decoder starts afresh.
  private static func decode(_ pieces: [SoundPiece], in current: inout Playing) -> [Step] {
    let frames = current.decoder.frames
    var steps: [Step] = []
    for piece in pieces {
      switch piece {
      case .sound(let opus):
        guard let samples = current.decoder.decode(opus) else {
          current.tally.undecoded += 1
          steps.append(.gap(frames))
          continue
        }
        // A packet the decoder took but gave nothing for, as at a run's start, still costs its time.
        steps.append(samples.isEmpty ? .gap(frames) : .sound(samples))
      case .missing:
        current.tally.missing += 1
        steps.append(.gap(frames))
      case .quiet:
        steps.append(.end)
        current.decoder.reset()
      }
    }
    return steps
  }
}
