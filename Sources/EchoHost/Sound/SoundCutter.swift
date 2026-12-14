import EchoWire

/// Cuts what the Mac plays into packets for its codec, as it comes, timed by the host time of each packet's first
/// sample. A packet of nothing but silence ends a run of sound: one silent packet more is encoded, so the codec gives
/// out the sound's last moments it still held, then the quiet mark, and the codec starts afresh for the next run. A
/// jump in the capture's times ends the run the same way, what was cut so far filled out with silence and the codec's
/// last moments carried out by a silent packet too. A packet the codec made nothing of still takes its time, as lost;
/// only the first after it starts afresh may make nothing, as the codec may hold it back. Nothing is made for silence
/// from the start.
struct SoundCutter {
  private let channels: Int
  private let frames: Int
  private let packetNanoseconds: UInt64
  private var packet: [Float]
  private var filled = 0
  private var packetAt: UInt64 = 0
  // When the next sample was due, from the last one taken.
  private var due: UInt64?
  private var playing = false
  // Whether the codec has made a packet since it started afresh, or was let make none once: the first it is handed may
  // make none, and any after that are lost.
  private var primed = false

  /// A cutter for a codec's packets.
  ///
  /// - Parameters:
  ///   - channels: The channels, interleaved.
  ///   - frames: The samples a packet holds, in each channel.
  init(channels: Int, frames: Int) {
    self.channels = max(channels, 1)
    self.frames = max(frames, 1)
    packetNanoseconds = Self.nanoseconds(self.frames)
    packet = [Float](repeating: 0, count: self.frames * self.channels)
  }

  /// Takes what the Mac played, interleaved, from the host time of its first sample.
  ///
  /// - Parameters:
  ///   - samples: The samples, interleaved, whole frames.
  ///   - time: The host time of the first, in nanoseconds.
  ///   - codec: What encodes each packet.
  /// - Returns: What is ready to send, in order.
  mutating func take(_ samples: [Float], at time: UInt64, codec: some SoundCodec) -> [SoundChunk] {
    var chunks: [SoundChunk] = []
    // Samples that don't follow on from the last by more than a packet's time are a jump: what was cut so far ends.
    if let due, time > due + packetNanoseconds || due > time + packetNanoseconds {
      if filled > 0 {
        for index in filled..<packet.count {
          packet[index] = 0
        }
        filled = packet.count
        cut(into: &chunks, codec: codec)
      }
      drain(into: &chunks, codec: codec)
    }
    let whole = samples.count / channels * channels
    var taken = 0
    while taken < whole {
      if filled == 0 {
        packetAt = time + Self.nanoseconds(taken / channels)
      }
      let moved = min(packet.count - filled, whole - taken)
      for index in 0..<moved {
        packet[filled + index] = samples[taken + index]
      }
      filled += moved
      taken += moved
      if filled == packet.count {
        cut(into: &chunks, codec: codec)
      }
    }
    due = time + Self.nanoseconds(whole / channels)
    return chunks
  }

  // A whole packet: sound encoded, or silence, which ends a run that was playing.
  private mutating func cut(into chunks: inout [SoundChunk], codec: some SoundCodec) {
    filled = 0
    guard packet.contains(where: { $0 != 0 }) else {
      if playing {
        // The silent packet carries out what the codec still held of the sound.
        encode(at: packetAt, into: &chunks, codec: codec)
        endRun(at: packetAt + packetNanoseconds, into: &chunks, codec: codec)
      }
      return
    }
    playing = true
    encode(at: packetAt, into: &chunks, codec: codec)
  }

  // A run still playing ends as silence would end it: one silent packet carries out what the codec held, after the
  // last packet cut, then the quiet mark.
  private mutating func drain(into chunks: inout [SoundChunk], codec: some SoundCodec) {
    guard playing else {
      return
    }
    for index in packet.indices {
      packet[index] = 0
    }
    packetAt += packetNanoseconds
    encode(at: packetAt, into: &chunks, codec: codec)
    endRun(at: packetAt + packetNanoseconds, into: &chunks, codec: codec)
  }

  private mutating func encode(at: UInt64, into chunks: inout [SoundChunk], codec: some SoundCodec) {
    if let opus = codec.encode(packet) {
      chunks.append(.sound(opus, at: at))
    } else if primed {
      chunks.append(.lost(at: at))
    }
    primed = true
  }

  private mutating func endRun(at: UInt64, into chunks: inout [SoundChunk], codec: some SoundCodec) {
    guard playing else {
      return
    }
    chunks.append(.quiet(at: at))
    codec.reset()
    playing = false
    primed = false
  }

  private static func nanoseconds(_ frames: Int) -> UInt64 {
    UInt64(frames) * 1_000_000_000 / UInt64(SoundProfile.sampleRate)
  }
}
