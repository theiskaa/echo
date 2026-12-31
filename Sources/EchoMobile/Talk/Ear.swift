import AVFAudio
import Speech
import Synchronization

/// Turns what the microphone gives into what the speech engine takes, in the order it came, and tells how loud it is.
/// A class, as its `Mutex` can't be copied, and not an actor, as the microphone's queue can't wait for one: the lock
/// keeps that queue apart from the listener, which closes it.
///
/// Unsafe: a converter asks for its input, and a buffer hands its samples, through C pointers. The status is written
/// inside the call that lends it, and samples are read only within the frames the buffer holds.
nonisolated final class Ear: Sendable {
  private struct State {
    // Made for the first buffer's format.
    var converter: AVAudioConverter?
    // The host time after which no more is wanted, and who is told once that much is in.
    var last: (time: UInt64, isIn: @Sendable () -> Void)?
    var opened = false
    var hasSound = false
    var closed = false
  }

  // The silence after the last sound, in seconds. It has the engine hear a word cut short: "Zürich" cut 100 ms early
  // is lost without it. It also ends a listening with no sound, whose results never end by themselves (measured).
  private static let silence = 0.3
  // Loudness is told 50 times a second, about five to each tenth of a second the microphone gives. Not measured: enough
  // for a meter to look alive.
  private static let levelRate = 50.0
  // Room for what the converter kept of the last buffer, in samples: with this it is never over 19 ms behind (measured
  // on a Mac).
  private static let kept = 64.0

  private let format: AVAudioFormat
  private let input: AsyncStream<AnalyzerInput>.Continuation
  private let heard: AsyncStream<Heard>.Continuation
  private let state = Mutex(State())

  /// An ear for one listening.
  ///
  /// - Parameters:
  ///   - format: What the speech engine takes, in whole 16-bit samples.
  ///   - input: Takes the sound, and ends as the ear closes.
  ///   - heard: Told of the first sound, and how loud each is.
  init(
    to format: AVAudioFormat,
    input: AsyncStream<AnalyzerInput>.Continuation,
    heard: AsyncStream<Heard>.Continuation
  ) {
    self.format = format
    self.input = input
    self.heard = heard
  }

  /// Whether the microphone gave any sound at all, however faint: one switched off gives nothing but zeros, from which
  /// the engine made up a word 3 times in 13 (measured on a Mac), and never from faint noise in 30.
  var hasSound: Bool {
    state.withLock { $0.hasSound }
  }

  /// Takes the microphone's next sound; nothing once closed.
  ///
  /// - Parameters:
  ///   - buffer: The sound.
  ///   - time: When it began.
  func take(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime) {
    let length = Double(buffer.frameLength) / buffer.format.sampleRate
    let end = time.hostTime + AVAudioTime.hostTime(forSeconds: length)
    // Given on inside the lock, so nothing goes out of its order.
    let isIn = state.withLock { state -> (@Sendable () -> Void)? in
      guard !state.closed else {
        return nil
      }
      if let sound = convert(buffer, with: &state.converter) {
        if !state.opened {
          state.opened = true
          heard.yield(.open)
        }
        let levels = Self.levels(of: sound)
        state.hasSound = state.hasSound || levels.contains { $0 > 0 }
        heard.yield(.levels(levels))
        input.yield(AnalyzerInput(buffer: sound))
      }
      guard let last = state.last, end >= last.time else {
        return nil
      }
      state.last = nil
      return last.isIn
    }
    isIn?()
  }

  /// Nothing said after a moment is wanted.
  ///
  /// - Parameters:
  ///   - time: The moment, as a host time.
  ///   - isIn: Called once the sound up to then is in, on the microphone's queue.
  func hear(until time: UInt64, _ isIn: @escaping @Sendable () -> Void) {
    state.withLock { $0.last = (time, isIn) }
  }

  /// Follows the last sound with silence and ends the input.
  func close() {
    state.withLock { state in
      guard !state.closed else {
        return
      }
      state.closed = true
      let frames = AVAudioFrameCount(format.sampleRate * Self.silence)
      if let quiet = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) {
        // A buffer is made cleared.
        quiet.frameLength = frames
        input.yield(AnalyzerInput(buffer: quiet))
      }
      input.finish()
    }
  }

  // The sound as the engine takes it, less the little the converter keeps for the next; nil when it can't be made, or
  // none is ready.
  private func convert(_ buffer: AVAudioPCMBuffer, with made: inout AVAudioConverter?) -> AVAudioPCMBuffer? {
    let converter = made ?? AVAudioConverter(from: buffer.format, to: format)
    made = converter
    let room = Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate + Self.kept
    let frames = AVAudioFrameCount(room)
    guard let converter, let sound = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
      return nil
    }
    var lent = false
    let status = unsafe converter.convert(to: sound, error: nil) { _, status in
      unsafe status.pointee = lent ? .noDataNow : .haveData
      defer { lent = true }
      return lent ? nil : buffer
    }
    return status == .error || sound.frameLength == 0 ? nil : sound
  }

  // The loudest sample of each even step, from 0 to 1.
  private static func levels(of sound: AVAudioPCMBuffer) -> [Float] {
    guard let planes = unsafe sound.int16ChannelData else {
      return []
    }
    let samples = unsafe UnsafeBufferPointer(start: planes[0], count: Int(sound.frameLength))
    let whole = Double(samples.count) / sound.format.sampleRate * levelRate
    let steps = max(1, Int(whole.rounded()))
    let each = 0..<steps
    return each.map { step in
      let range = samples.count * step / steps..<samples.count * (step + 1) / steps
      let peak = unsafe samples[range].reduce(0) { max($0, abs(Int($1))) }
      return min(1, Float(peak) / Float(Int16.max))
    }
  }
}
