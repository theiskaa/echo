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

  @Test("sound comes out a packet per packet's worth, timed from the first sample, then one quiet mark for silence")
  func packets() throws {
    let profile = SoundProfile.local
    let encoder = try #require(SoundEncoder(profile: profile))
    let frames = profile.samplesPerPacket
    var chunks = encoder.take(Self.tone(frames: frames * 5 + frames / 2, channels: 2), at: 1_000)
    chunks += encoder.take([Float](repeating: 0, count: frames * 2 * 3), at: 0)
    let sounds = chunks.filter {
      if case .sound = $0 { true } else { false }
    }
    #expect(sounds.count >= 4)
    #expect(sounds.first.map { if case .sound(_, let at) = $0 { at } else { 0 } } ?? 0 >= 1_000)
    #expect(chunks.last == .quiet(at: 1_000 + 6 * 10_000_000))
    #expect(chunks.filter { $0 == .quiet(at: 1_000 + 6 * 10_000_000) }.count == 1)
    let longest =
      sounds.map { if case .sound(let opus, _) = $0 { opus.count } else { 0 } }
      .max() ?? 0
    #expect(longest <= SoundPacket.longestOpus)
  }

  @Test("silence from the start makes nothing at all")
  func silence() throws {
    let encoder = try #require(SoundEncoder(profile: .cellular))
    #expect(encoder.take([Float](repeating: 0, count: 960 * 4), at: 0).isEmpty)
  }
}
