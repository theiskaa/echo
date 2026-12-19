import Testing

@testable import EchoHost

struct SoundCutterTests {
  // A codec that numbers what it is handed, primes on the first after each reset, and fails when told.
  private final class Codec {
    var handed: [[Float]] = []
    var resets = 0
    var fails: Set<Int> = []
    private var primed = false

    func encode(_ samples: [Float]) -> [UInt8]? {
      handed.append(samples)
      guard primed else {
        primed = true
        return nil
      }
      return fails.contains(handed.count) ? nil : [UInt8(handed.count)]
    }

    func reset() {
      resets += 1
      primed = false
    }

    // The cutter's seam over this stand-in.
    var seam: SoundCodec {
      SoundCodec(encode: encode, reset: reset)
    }
  }

  // Nanoseconds for frames at 48 kHz.
  private static func at(_ frames: Int) -> UInt64 {
    UInt64(frames) * 1_000_000_000 / 48_000
  }

  @Test("sound is cut into packets timed by their first sample, the codec's first one priming, across callbacks")
  func packets() {
    let codec = Codec()
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    var chunks = cutter.take([1, 1, 1, 1, 1, 1], at: 0)
    chunks += cutter.take([1, 1, 1, 1, 1, 1], at: Self.at(6))
    #expect(codec.handed.count == 3)
    #expect(chunks == [.sound([2], at: Self.at(4)), .sound([3], at: Self.at(8))])
  }

  @Test("silence after sound carries out the codec's last moments in one silent packet, then quiet, then afresh")
  func silenceEndsTheRun() {
    let codec = Codec()
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    _ = cutter.take([1, 1, 1, 1, 1, 1, 1, 1], at: 0)
    let ending = cutter.take([0, 0, 0, 0, 0, 0, 0, 0], at: Self.at(8))
    #expect(ending == [.sound([3], at: Self.at(8)), .quiet(at: Self.at(8) + Self.at(4))])
    #expect(codec.resets == 1)
    #expect(codec.handed.count == 3)
  }

  @Test("silence from the start makes nothing at all")
  func silenceFirst() {
    let codec = Codec()
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    #expect(cutter.take([Float](repeating: 0, count: 16), at: 0).isEmpty)
    #expect(codec.handed.isEmpty)
  }

  @Test("a packet the codec makes nothing of, once primed, still takes its time as lost")
  func lost() {
    let codec = Codec()
    codec.fails = [3]
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    let chunks = cutter.take([Float](repeating: 1, count: 16), at: 0)
    #expect(chunks == [.sound([2], at: Self.at(4)), .lost(at: Self.at(8)), .sound([4], at: Self.at(12))])
  }

  @Test("a jump in the capture's times fills out what was cut, carries out the codec's tail, then ends the run")
  func jump() {
    let codec = Codec()
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    _ = cutter.take([1, 1, 1, 1, 1, 1], at: 0)
    let after = cutter.take([1, 1, 1, 1], at: Self.at(6) + 1_000_000_000)
    #expect(codec.handed[1] == [1, 1, 0, 0])
    #expect(codec.handed[2] == [0, 0, 0, 0])
    let tail: [SoundChunk] = [.sound([2], at: Self.at(4)), .sound([3], at: Self.at(4) * 2), .quiet(at: Self.at(4) * 3)]
    #expect(after.prefix(3) == tail[...])
    #expect(codec.resets == 1)
  }

  @Test("a jump right after a whole packet of sound still carries out the codec's tail before the run ends")
  func jumpAfterWhole() {
    let codec = Codec()
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    _ = cutter.take([1, 1, 1, 1, 1, 1, 1, 1], at: 0)
    let after = cutter.take([1, 1, 1, 1], at: Self.at(8) + 1_000_000_000)
    #expect(after.prefix(2) == [.sound([3], at: Self.at(4) * 2), .quiet(at: Self.at(4) * 3)][...])
  }

  @Test("a codec that never makes a packet has only its first let off: every one after is lost, so it is seen")
  func neverPrimes() {
    let codec = Codec()
    codec.fails = Set(1...8)
    var cutter = SoundCutter(channels: 1, frames: 4, codec: codec.seam)
    let chunks = cutter.take([Float](repeating: 1, count: 16), at: 0)
    #expect(chunks == [.lost(at: Self.at(4)), .lost(at: Self.at(8)), .lost(at: Self.at(12))])
  }
}
