import Testing

@testable import EchoHost

struct SoundSamplesTests {
  private static func bytes(_ samples: [Float]) -> [UInt8] {
    samples.flatMap { sample in
      let bits = sample.bitPattern
      return [0, 8, 16, 24].map { UInt8(truncatingIfNeeded: bits >> $0) }
    }
  }

  @Test("one channel after another is interleaved, frame by frame")
  func planar() {
    let bytes = Self.bytes([1, 2, 3, -1, -2, -3])
    #expect(SoundSamples.interleaved(bytes, frames: 3, channels: 2, planar: true) == [1, -1, 2, -2, 3, -3])
  }

  @Test("samples already interleaved are kept as they come")
  func interleaved() {
    let bytes = Self.bytes([1, -1, 2, -2])
    #expect(SoundSamples.interleaved(bytes, frames: 2, channels: 2, planar: false) == [1, -1, 2, -2])
  }

  @Test("bytes that aren't the frames' worth are refused")
  func wrongLength() {
    let bytes = Self.bytes([1, 2, 3])
    #expect(SoundSamples.interleaved(bytes, frames: 2, channels: 2, planar: true) == nil)
    #expect(SoundSamples.interleaved([], frames: 0, channels: 2, planar: true) == nil)
  }
}
