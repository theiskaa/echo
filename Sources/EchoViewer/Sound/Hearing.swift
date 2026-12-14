import EchoWire
import Foundation
import Synchronization

/// What one link's sound plays: the setup the shared Mac made, its queue, its decoder and the speaker, from the moment
/// a setup is prepared until it stops. A prepared setup plays nothing until it is told to, once its ready is committed,
/// so nothing arrives at the speaker before the person's ask is sure. The session's one datagram reader hands it each
/// datagram; nothing is read until the first setup.
final class Hearing: Sendable {
  /// How long the queue waits for a packet missing before it gives it up. Not measured yet: two 20 ms packets.
  static let waitAtMost = Duration.milliseconds(40)

  private struct Playing {
    let epoch: UInt32
    var queue: SoundQueue
    let decoder: SoundDecoder
    let sink: SoundSink
    var plays = false
  }

  private let output: SoundOutput
  private let playing = Mutex<Playing?>(nil)
  private let woken: AsyncStream<Void>
  private let wake: AsyncStream<Void>.Continuation

  /// Hearing through an output.
  ///
  /// - Parameter output: The speaker.
  init(output: SoundOutput) {
    self.output = output
    (woken, wake) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// How many packets of a profile the queue lets wait for one missing.
  ///
  /// - Parameter profile: The profile.
  /// - Returns: The packets, 1 or more.
  static func depth(for profile: SoundProfile) -> Int {
    max(1, Int(waitAtMost / profile.packetDuration))
  }

  /// Gets ready for a setup, playing nothing yet: the speaker opened and the decoder told its cookie, and the reader
  /// woken.
  ///
  /// - Parameters:
  ///   - setup: The setup.
  ///   - ended: Called once if the speaker's output changes under it, after what played is silenced.
  /// - Returns: Whether it is ready.
  func prepare(_ setup: SoundSetup, ended: @escaping @Sendable () -> Void) async -> Bool {
    await stop()
    let epoch = setup.epoch
    let opened = await output.open(setup.profile.channels) { [weak self] in
      self?.silence(epoch)
      ended()
    }
    guard let sink = opened else {
      return false
    }
    let made = playing.withLock { playing in
      guard let decoder = SoundDecoder(setup) else {
        return false
      }
      let queue = SoundQueue(epoch: epoch, depth: Self.depth(for: setup.profile))
      playing = Playing(epoch: epoch, queue: queue, decoder: decoder, sink: sink)
      return true
    }
    guard made else {
      await sink.stop()
      return false
    }
    wake.yield()
    return true
  }

  /// Plays what arrives for a prepared setup from now.
  ///
  /// - Parameter epoch: The setup's epoch.
  func play(_ epoch: UInt32) {
    playing.withLock { playing in
      if playing?.epoch == epoch {
        playing?.plays = true
      }
    }
  }

  /// Plays a datagram's sound, if it is the playing setup's; any other, or one that can't be read, is dropped.
  ///
  /// - Parameter datagram: The datagram.
  func take(_ datagram: Data) async {
    guard let packet = try? SoundPacket(datagram: datagram) else {
      return
    }
    let played = playing.withLock { playing -> (SoundSink, [Float])? in
      guard var current = playing, current.plays else {
        return nil
      }
      let pieces = current.queue.put(SoundPacketArrival(packet))
      playing = current
      var samples: [Float] = []
      for piece in pieces {
        switch piece {
        case .sound(let opus):
          samples += current.decoder.decode(opus)
        case .missing:
          // Silence in its place: Apple's decoder conceals a loss differently on each system.
          samples += [Float](repeating: 0, count: current.decoder.frames * current.decoder.channels)
        case .quiet:
          break
        }
      }
      return (current.sink, samples)
    }
    if let (sink, samples) = played, !samples.isEmpty {
      await sink.play(samples)
    }
  }

  /// Silences what plays at once, whatever the network or the session's sound is doing: nothing more is taken, and
  /// the speaker stops on its own. Only the setup of `epoch` is silenced when one is given.
  ///
  /// - Parameter epoch: The setup to silence; any when nil.
  func silence(_ epoch: UInt32? = nil) {
    let silenced = playing.withLock { playing -> SoundSink? in
      guard let current = playing, epoch == nil || current.epoch == epoch else {
        return nil
      }
      playing = nil
      return current.sink
    }
    guard let silenced else {
      return
    }
    // Unstructured: the speaker stops on its own actor, and nothing waits for it; nothing reaches it meanwhile.
    Task { await silenced.stop() }
  }

  /// Stops playing, if anything plays.
  func stop() async {
    let stopped = playing.withLock { playing in
      defer { playing = nil }
      return playing?.sink
    }
    await stopped?.stop()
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
}
