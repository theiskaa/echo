import EchoWire
import Foundation
import Testing

@testable import EchoHost

struct SoundEncoderTests {
  // A quiet tone, interleaved, for a profile's channels.
  private static func tone(frames: Int, channels: Int) -> [Float] {
    let all = 0..<frames
    return all.flatMap { frame in
      let value = Float(0.1 * sin(Double(frame) * 2 * Double.pi * 440 / Double(SoundProfile.sampleRate)))
      return [Float](repeating: value, count: channels)
    }
  }

  @Test("every profile's encoder gives a cookie a setup can carry, before anything is encoded")
  func cookies() throws {
    for profile in [SoundProfile.local, .tailnet, .poorPath, .cellular, .lowData] {
      let encoder = try #require(SoundEncoder(profile: profile))
      #expect(SoundSetup(epoch: 1, profile: profile, cookie: encoder.cookie) != nil)
    }
  }

  @Test("each packet's samples come out as one Opus packet of one frame of the profile's length, within a datagram")
  func packets() throws {
    for profile in [SoundProfile.local, .cellular] {
      let encoder = try #require(SoundEncoder(profile: profile))
      let frames = profile.samplesPerPacket
      let tone = Self.tone(frames: frames * 8, channels: profile.channels)
      var made: [[UInt8]] = []
      for packet in 0..<8 {
        let start = packet * frames * profile.channels
        if let opus = encoder.encode(Array(tone[start..<(start + frames * profile.channels)])) {
          made.append(opus)
        }
      }
      // The first may be taken in without a packet, as the encoder primes.
      #expect(made.count >= 7)
      for opus in made {
        #expect(opus.count <= SoundPacket.longestOpus)
      }
    }
  }

  @Test("a packet of the wrong length makes nothing, and the encoder goes on after a reset")
  func wrongLengthAndReset() throws {
    let encoder = try #require(SoundEncoder(profile: .local))
    #expect(encoder.encode([0.1, 0.1]) == nil)
    encoder.reset()
    let frames = SoundProfile.local.samplesPerPacket
    var made = 0
    for _ in 0..<3 where encoder.encode(Self.tone(frames: frames, channels: 2)) != nil {
      made += 1
    }
    #expect(made >= 2)
  }

  @Test("a cutter made with the encoder sends the very bytes the encoder makes for each packet, in order")
  func cutterSendsTheEncodersBytes() throws {
    let profile = SoundProfile.local
    let (frames, channels) = (profile.samplesPerPacket, profile.channels)
    let tone = Self.tone(frames: frames * 8, channels: channels)
    let direct = try #require(SoundEncoder(profile: profile))
    let made = (0..<8)
      .compactMap { packet in
        let start = packet * frames * channels
        return direct.encode(Array(tone[start..<(start + frames * channels)]))
      }
    let encoder = try #require(SoundEncoder(profile: profile))
    var cutter = SoundCutter(channels: channels, frames: frames, codec: SoundCodec(encoder))
    let sent = cutter.take(tone, at: 0)
      .compactMap { chunk -> [UInt8]? in
        guard case .sound(let opus, _) = chunk else {
          return nil
        }
        return opus
      }
    #expect(!made.isEmpty)
    #expect(sent == made)
  }
}
