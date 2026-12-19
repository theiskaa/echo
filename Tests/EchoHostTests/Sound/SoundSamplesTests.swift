import CoreMedia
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

  @Test("more channels mix down to one, or keep their first two; one channel plays on two")
  func fitted() {
    #expect(SoundSamples.fit([1, 3, 2, 4], from: 2, to: 1) == [2, 3])
    #expect(SoundSamples.fit([1, 2, 3, 4, 5, 6], from: 3, to: 2) == [1, 2, 4, 5])
    #expect(SoundSamples.fit([1, 2], from: 1, to: 2) == [1, 1, 2, 2])
    #expect(SoundSamples.fit([1, 2], from: 2, to: 2) == [1, 2])
  }

  @Test("only 48 kHz little-endian 32-bit float is taken, interleaved or one channel after another")
  func formats() {
    let flags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked
    func format(
      rate: Double = 48_000,
      flags: AudioFormatFlags,
      bits: UInt32 = 32,
      padded: UInt32 = 0
    ) -> AudioStreamBasicDescription {
      let bytes = (flags & kAudioFormatFlagIsNonInterleaved != 0 ? 4 : 8) + padded
      return AudioStreamBasicDescription(
        mSampleRate: rate,
        mFormatID: kAudioFormatLinearPCM,
        mFormatFlags: flags,
        mBytesPerPacket: bytes,
        mFramesPerPacket: 1,
        mBytesPerFrame: bytes,
        mChannelsPerFrame: 2,
        mBitsPerChannel: bits,
        mReserved: 0
      )
    }
    #expect(SoundSamples.layout(format(flags: flags)) == false)
    #expect(SoundSamples.layout(format(flags: flags | kAudioFormatFlagIsNonInterleaved)) == true)
    #expect(SoundSamples.layout(format(rate: 44_100, flags: flags)) == nil)
    #expect(SoundSamples.layout(format(flags: flags | kAudioFormatFlagIsBigEndian)) == nil)
    #expect(SoundSamples.layout(format(flags: kAudioFormatFlagIsSignedInteger, bits: 16)) == nil)
    #expect(SoundSamples.layout(format(flags: flags, padded: 4)) == nil)
    #expect(SoundSamples.layout(format(flags: flags | kAudioFormatFlagIsNonInterleaved, padded: 4)) == nil)
  }

  @Test("a sample that isn't a number, or is infinite, is read as silence")
  func notANumber() {
    var bytes: [UInt8] = []
    for sample in [Float.nan, .infinity, 0.5, -.infinity] {
      let bits = sample.bitPattern
      bytes += [0, 8, 16, 24].map { UInt8(truncatingIfNeeded: bits >> UInt32($0)) }
    }
    #expect(SoundSamples.interleaved(bytes, frames: 2, channels: 2, planar: false) == [0, 0, 0.5, 0])
  }
}
