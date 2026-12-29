import AVFAudio
import Speech
import Synchronization
import Testing

@testable import EchoMobile

/// What the speech engine is given of a microphone's sound, and what is told of it, with buffers made here.
struct EarTests {
  // What the microphone gives.
  private let microphone: AVAudioFormat
  private let ear: Ear
  private let inputs: AsyncStream<AnalyzerInput>
  private let heard: AsyncStream<Heard>
  private let telling: AsyncStream<Heard>.Continuation

  init() throws {
    microphone = try #require(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1))
    // What the engine takes.
    let taken = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16_000, channels: 1, interleaved: true)
    let input: AsyncStream<AnalyzerInput>.Continuation
    (inputs, input) = AsyncStream.makeStream()
    (heard, telling) = AsyncStream.makeStream()
    ear = Ear(to: try #require(taken), input: input, heard: telling)
  }

  // A tenth of a second of sound, each of its even steps as loud as said.
  private func sound(_ steps: [Float]) throws -> AVAudioPCMBuffer {
    let buffer = try #require(AVAudioPCMBuffer(pcmFormat: microphone, frameCapacity: 4_800))
    buffer.frameLength = 4_800
    let samples = try #require(buffer.floatChannelData)[0]
    for frame in 0..<4_800 {
      samples[frame] = steps[frame * steps.count / 4_800]
    }
    return buffer
  }

  // Every sample the engine was given, from 0 to 1, once the ear closed.
  private func samples() async throws -> [Float] {
    var samples: [Float] = []
    for await input in inputs {
      let buffer = input.buffer
      let plane = try #require(buffer.int16ChannelData)[0]
      // The samples go with their buffer.
      withExtendedLifetime(buffer) {
        for frame in 0..<Int(buffer.frameLength) {
          samples.append(Float(plane[frame]) / Float(Int16.max))
        }
      }
    }
    return samples
  }

  @Test("sound is given in the order it came, then three tenths of a second of silence, and nothing after the close")
  func orderThenSilence() async throws {
    for level: Float in [0.2, 0.4, 0.6] {
      ear.take(try sound([level]), at: AVAudioTime(hostTime: 0))
    }
    ear.close()
    ear.take(try sound([0.8]), at: AVAudioTime(hostTime: 0))
    let samples = try await samples()
    let spoken = samples.dropLast(4_800)
    // Less the little the converter keeps for the next.
    let about = 4_400...4_800
    try #require(about.contains(spoken.count))
    for (middle, level) in [(800, Float(0.2)), (2_400, 0.4), (4_000, 0.6)] {
      #expect(abs(spoken[middle] - level) < 0.01)
    }
    #expect(Array(samples.suffix(4_800)) == [Float](repeating: 0, count: 4_800))
  }

  @Test("an ear that heard nothing still gives silence as it closes, without which the engine never ends")
  func silenceAlone() async throws {
    ear.close()
    #expect(try await samples() == [Float](repeating: 0, count: 4_800))
  }

  @Test("a microphone switched off, which gives nothing but zeros, has no sound, and one that hears faintly has")
  func hasSound() throws {
    ear.take(try sound([0]), at: AVAudioTime(hostTime: 0))
    #expect(!ear.hasSound)
    ear.take(try sound([0.001]), at: AVAudioTime(hostTime: 0))
    #expect(ear.hasSound)
  }

  @Test("the first sound says speak now, once, and each tenth of a second tells five levels, the oldest first")
  func levels() async throws {
    ear.take(try sound([0.1, 0.1, 0.1, 0.1, 0.1]), at: AVAudioTime(hostTime: 0))
    ear.take(try sound([0.1, 0.3, 0.5, 0.7, 0.9]), at: AVAudioTime(hostTime: 0))
    telling.finish()
    var opens = 0
    var levels: [[Float]] = []
    for await heard in heard {
      switch heard {
      case .open:
        #expect(levels.isEmpty)
        opens += 1
      case .levels(let told): levels.append(told)
      case .words, .ended: Issue.record("an ear tells only sound")
      }
    }
    #expect(opens == 1)
    let last = try #require(levels.last)
    #expect(levels.count == 2 && last.count == 5)
    // A step's edge rings a little as the rate changes.
    for (told, level) in zip(last, [Float(0.1), 0.3, 0.5, 0.7, 0.9]) {
      #expect(abs(told - level) < 0.1)
    }
  }

  @Test("the sound up to the moment wanted is in once a buffer reaches it, told once")
  func upToTheMoment() throws {
    let isIn = Mutex(0)
    let tenth = AVAudioTime.hostTime(forSeconds: 0.1)
    ear.hear(until: tenth * 3 / 2) { isIn.withLock { $0 += 1 } }
    ear.take(try sound([0.5]), at: AVAudioTime(hostTime: 0))
    #expect(isIn.withLock { $0 } == 0)
    ear.take(try sound([0.5]), at: AVAudioTime(hostTime: tenth))
    #expect(isIn.withLock { $0 } == 1)
    ear.take(try sound([0.5]), at: AVAudioTime(hostTime: tenth * 2))
    #expect(isIn.withLock { $0 } == 1)
  }
}
