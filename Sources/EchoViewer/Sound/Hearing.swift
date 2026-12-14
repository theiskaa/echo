import EchoWire
import Foundation
import Synchronization

/// What one link's sound plays: the setup the shared Mac made, its queue, its decoder and the speaker, from the moment
/// a setup is prepared until it stops. The session's one datagram reader hands it each datagram; nothing is read
/// until the first setup.
final class Hearing: Sendable {
  /// How long the queue waits for a packet missing before it gives it up. Not measured yet: two 20 ms packets.
  static let waitAtMost = Duration.milliseconds(40)

  private struct Playing {
    var queue: SoundQueue
    let decoder: SoundDecoder
    let sink: SoundSink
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

  /// Gets ready for a setup: the speaker opened and the decoder told its cookie, and the reader woken.
  ///
  /// - Parameters:
  ///   - setup: The setup.
  ///   - ended: Called once if the speaker's output changes under it and it stops.
  /// - Returns: Whether it is ready.
  func prepare(_ setup: SoundSetup, ended: @escaping @Sendable () -> Void) async -> Bool {
    await stop()
    guard let sink = await output.open(setup.profile.channels, ended) else {
      return false
    }
    let made = playing.withLock { playing in
      guard let decoder = SoundDecoder(setup) else {
        return false
      }
      let queue = SoundQueue(epoch: setup.epoch, depth: Self.depth(for: setup.profile))
      playing = Playing(queue: queue, decoder: decoder, sink: sink)
      return true
    }
    guard made else {
      await sink.stop()
      return false
    }
    wake.yield()
    return true
  }

  /// Plays a datagram's sound, if it is the setup's; any other, or one that can't be read, is dropped.
  ///
  /// - Parameter datagram: The datagram.
  func take(_ datagram: Data) async {
    guard let packet = try? SoundPacket(datagram: datagram) else {
      return
    }
    let played = playing.withLock { playing -> (SoundSink, [Float])? in
      guard var current = playing else {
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
